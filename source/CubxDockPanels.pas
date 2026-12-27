{
 This file is part of the Cubx component library.

 MIT License

 Copyright (c) 2026 The Cubx authors

 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:

 The above copyright notice and this permission notice shall be included in
 all copies or substantial portions of the Software.

 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 THE SOFTWARE.
}

unit CubxDockPanels;

{$mode objfpc}{$H+}

{ ---------------------------------------------------------------------------
  CubxDockPanels — the dockable-panel system: MultiDock containers, splitter
  bars and dockable panels (the phase-3 chain's final runtime unit).

  Port notes (details in the architecture notes):
  - The VCL scaling-framework machinery is dropped: DefaultScalingFlags does
    not exist in LCL, and the legacy design's CM_SPCHANGESCALE async message pair
    (a workaround for TCustomForm.ScaleForPPIRect ordering) is not ported —
    scaling is driven by CubxDpi, and the base TCubxDock.ChangeScale
    BeginUpdate/EndUpdate wrapper is inherited.
  - The ported base TCubxDock has no ValidateInsert/ValidateContainer
    virtuals, so the legacy design's container-validation overrides are dropped
    (NOTE at the sites).
  - The legacy design's exported XP-style painters are ported as local
    dispatching painters (pass 8.5): the sknNone/sknWindows merged
    bodies plus the sknSkin option paints; the legacy design's
    style-backend branches drop with that backend.
  - The registry position helpers are dropped (they would pull the
    fcl-registry package into the runtime library); the INI helpers arrive
    with the persistence pass.
  - The legacy design keeps a private FDockForms list on the panel with
    AddDockForm/RemoveDockForm/Notification overrides; the ported base
    TCubxCustomDockableWindow already tracks docked forms identically, so
    those members are inherited instead.
}

interface

uses
  Windows, Classes, SysUtils, Controls, Graphics, ImgList, Forms,
  ExtCtrls, ComCtrls, IniFiles, Types, LCLType, LMessages,
  CubxDpi, CubxCommon, CubxDock, CubxItem, CubxToolbar, CubxSkinItems,
  CubxToolWindow, CubxSkins;

type
  TCubxCustomDockablePanel = class;
  TCubxCustomSplitter = class;

  { Dock state of a dockable panel: the window state before it was docked
    and the size to restore it to. }
  TCubxDockStateRec = record
    DockedState: TWindowState;
    RestoreSize: Integer;
    { NOTE: MinimizedHeight is a port-only addition (the legacy design has no
      equivalent). It records the window height at the moment the panel was
      minimized. LCL fires Resize for position changes as well (VCL fires it
      for size changes only), and a minimized panel's clamped window height
      leaves ClientHeight above MinClientHeight (CalcNCSizes counts the
      drag-handle strip while WMNCCalcSize only carves the border), so the
      Resize un-minimize guard must compare against this baseline instead
      of MinClientHeight alone — otherwise every dock arrange that merely
      repositions a minimized panel would clear its state. }
    MinimizedHeight: Integer;
  end;

  { Side of the MultiDock the panels are docked to. }
  TCubxDockPanelPosition = (
    dpxLeft,     // dpLeft
    dpxTop,      // dpTop
    dpxRight,    // dpRight
    dpxBottom,   // dpBottom
    dpxClient    // dpRight
  );

  { Resize mode used when a panel is appended/moved/resized inside a
    MultiDock. }
  TCubxDpResizeType = (
    dprtManualResize,       // Resize current DP and resize next sibling
                            // (or the previous sibling)
    dprtMinimizeOrRestore,  // Resize current DP and resize previous sibling
                            // (or the next sibling)
    dprtSplitResize,        // Resize after splitter is moved, and resize the
                            // next sibling (or the previous sibling)
    dprtAppendResize        // Resize after DP was appended, and resize the
                            // 1st sibling
  );

  TCubxWindowStateChangedEvent = procedure(Sender: TObject;
    AWindowState: TWindowState) of object;

  { TCubxCustomMultiDock }

  { A TCubxDock that hosts TCubxCustomDockablePanel children separated by
    splitter bars. }
  TCubxCustomMultiDock = class(TCubxDock)
  private
    FAutoSplitterVisibility: Boolean;
    FLimitToOneRow: Boolean;
    FLastSplitter: TCubxCustomSplitter;
    FPosition: TCubxDockPanelPosition;
    FReadingPositionData: Boolean;
    FUpdatingLateralSize: Boolean;
    FOnInsertRemoveBar: TCubxInsertRemoveEvent;
    FOnRequestDock: TCubxRequestDockEvent;
    procedure UpdateDPLateralSize(AWidth, AHeight: Integer);
    procedure SetPosition(const Value: TCubxDockPanelPosition);
    procedure SetLimitToOneRow(const Value: Boolean);
  protected
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure DoInsertRemoveBar(Sender: TObject; Inserting: Boolean;
      Bar: TCubxCustomDockableWindow); virtual;
      { OnInsertRemoveBar is republished }
    procedure DoRequestDock(Sender: TObject; Bar: TCubxCustomDockableWindow;
      var Accept: Boolean); virtual;
      { OnRequestDock is republished }
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    { NOTE: the legacy design also overrides ValidateInsert (rejecting plain
      docks); the ported base TCubxDock has no such virtual — dropped. }

    procedure InsertingOnEmptyDock(Splitter: TControl);
    function GetAdjacentSplitter(SpacingDelta: Integer = 1): TCubxCustomSplitter;
    property ReadingPositionData: Boolean read FReadingPositionData;
  public
    constructor Create(AOwner: TComponent); override;
    function IsVertical: Boolean;
    procedure GetDockablePanelList(DPList: TList);
    procedure GetDockablePanelDockIndex(DPList: TList;
      DP: TCubxCustomDockablePanel; out DPDockIndex: Integer);
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    procedure UpdateDockablePanelsDockPos;
    property UpdatingLateralSize: Boolean read FUpdatingLateralSize;
  published
    { Republish LimitToOneRow — the inherited LimitToOneRow should always be
      True; the MultiDock keeps its own storage. }
    property LimitToOneRow: Boolean read FLimitToOneRow
      write SetLimitToOneRow default True;
    property Position: TCubxDockPanelPosition read FPosition
      write SetPosition default dpxLeft;
    property AutoSplitterVisibility: Boolean read FAutoSplitterVisibility
      write FAutoSplitterVisibility default True;
    { Republish OnInsertRemoveBar — the MultiDock uses it to show/hide the
      splitter. }
    property OnInsertRemoveBar: TCubxInsertRemoveEvent read FOnInsertRemoveBar
      write FOnInsertRemoveBar;
    { Republish OnRequestDock — the MultiDock uses it to deny non-panels. }
    property OnRequestDock: TCubxRequestDockEvent read FOnRequestDock
      write FOnRequestDock;
  end;

  TCubxMultiDock = class(TCubxCustomMultiDock);

  { TCubxDockablePanelButtonOptions }

  { The min/max/close button set of a dockable panel's caption area. }
  TCubxDockablePanelButtonOptions = class(TCubxSkinButtonOptions)
  protected
    FDockablePanel: TCubxCustomDockablePanel;
    procedure ButtonsClick(Sender: TObject); override;
    procedure CreateButtons; override;
    function Restoring(B: TCubxSkinCustomItem): Boolean; override;
    procedure SetupButton(B: TCubxSkinCustomItem); override;
  public
    constructor Create(AParent: TWinControl); override;
  published
    property Maximize default False;
    property Minimize default False;
    property TitleBarMaxSize default 19;
  end;

  { TCubxDockablePanelToolbar }

  { The toolbar embedded in a dockable panel's caption area. }
  TCubxDockablePanelToolbar = class(TCubxSkinToolbar)
  protected
    function CanItemClick(Item: TCubxItem; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer): Boolean; override;
    function GetItemsTextColor(State: TCubxSkinStatesType): TColor; override;
    function GetRightAlignMargin: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    function GetParentDockablePanel: TCubxCustomDockablePanel;
  end;

  { TCubxCustomDockablePanel }

  { A dockable window that behaves like a panel: it embeds its own toolbar
    and dock (for the caption buttons), hosts docked forms, and participates
    in MultiDock splitting. }
  TCubxCustomDockablePanel = class(TCubxSkinCustomToolWindow, ICubxItems)
  private
    FDefaultDockedSize: Integer;
    FFixedDockedSize: Boolean;
    FFloatingClientHeight: Integer;
    FFloatingClientWidth: Integer;
    FIsDockedMoving: Boolean;
    FIsManualSizing: Boolean;
    FLoadedBarSize: TSize;
    FLoadedDockPos: Integer;
    FLoadedState: TWindowState;
    FOptions: TCubxDockablePanelButtonOptions;
    FShowCaption: Boolean;
    FShowCaptionWhenDocked: Boolean;
    FShowVerticalCaption: Boolean;
    FOnDrawCaptionPanel: TCubxDrawEvent;
    FOnWindowStateChanged: TCubxWindowStateChangedEvent;
    function CanSplitResize(EdgePosition: TCubxDockPosition): Boolean;
    procedure DockRequestDock(Sender: TObject;
      Bar: TCubxCustomDockableWindow; var Accept: Boolean);
    procedure DockResize(Sender: TObject);
    function InternalMaximize(Restore: Boolean): Boolean;
    procedure UpdateTitleBarRotation;
    function GetCaptionPanelSize: TPoint;
    function GetEffectiveHeight: Integer;
    function GetEffectiveWidth: Integer;
    function GetFloatingClientHeight: Integer;
    function GetFloatingClientWidth: Integer;
    function GetImages: TCustomImageList;
    function GetItems: TCubxItem;  { For the ICubxItems interface }
    function GetRootItems: TCubxRootItem;
    function GetToolbar: TCubxSkinToolbar;
    function GetView: TCubxToolbarView;
    procedure SetDefaultDockedSize(Value: Integer);
    procedure SetEffectiveHeight(const Value: Integer);
    procedure SetEffectiveWidth(const Value: Integer);
    procedure SetFloatingClientHeight(const Value: Integer);
    procedure SetFloatingClientWidth(const Value: Integer);
    procedure SetImages(const Value: TCustomImageList);
    procedure SetShowCaption(const Value: Boolean);
    procedure SetShowCaptionWhenDocked(const Value: Boolean);
    procedure SetShowVerticalCaption(const Value: Boolean);
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    procedure WMNCCalcSize(var Message: TLMessage); message WM_NCCALCSIZE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;
    procedure WMSetCursor(var Message: TLMessage); message WM_SETCURSOR;
  protected
    FPanel: TPanel;
    FToolbarDock: TCubxSkinDock;
    FToolbar: TCubxDockablePanelToolbar;
    FState: TCubxDockStateRec;
    { NOTE: the legacy design keeps its own FDockForms list plus
      AddDockForm/RemoveDockForm/Notification overrides; the ported base
      TCubxCustomDockableWindow already tracks docked forms identically, so
      those are inherited instead. }

    { Component }
    procedure ChangeScale(M, D: Integer); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Loaded; override;
    procedure SetParent(AParent: TWinControl); override;
    { NOTE: the legacy design also overrides ValidateContainer (raising when a
      plain dock is inserted instead of a MultiDock); the ported base has no
      such virtual — dropped. }

    { Sizing }
    procedure BeginDockedMoving;
    procedure BeginSplitResizing(HitTest: Integer);
    procedure ConstrainedResize(var MinWidth, MinHeight, MaxWidth,
      MaxHeight: TConstraintSize); override;
    procedure DoWindowStateChanged(AWindowState: TWindowState); virtual;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Resize; override;

    { Painting }
    procedure DoDrawCaptionPanel(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DockDrawBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure ToolbarDrawBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); override;

    property DefaultDockedSize: Integer read FDefaultDockedSize
      write SetDefaultDockedSize default 0;
    property FixedDockedSize: Boolean read FFixedDockedSize
      write FFixedDockedSize default False;
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read GetRootItems;
    property Options: TCubxDockablePanelButtonOptions read FOptions
      write FOptions;
    property ShowCaption: Boolean read FShowCaption write SetShowCaption
      default True;
    property ShowCaptionWhenDocked: Boolean read FShowCaptionWhenDocked
      write SetShowCaptionWhenDocked default True;
    property ShowVerticalCaption: Boolean read FShowVerticalCaption
      write SetShowVerticalCaption default False;
    property OnDrawCaptionPanel: TCubxDrawEvent read FOnDrawCaptionPanel
      write FOnDrawCaptionPanel;
    property OnWindowStateChanged: TCubxWindowStateChangedEvent
      read FOnWindowStateChanged write FOnWindowStateChanged;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    procedure DoneReadingPositionData(
      const Data: TCubxReadPositionData); override;
    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
    function IsResizable: Boolean;
    function IsVerticalTitleBar: Boolean;
    function Maximize: Boolean; virtual;
    function Maximized: Boolean;
    function Minimize: Boolean; virtual;
    function Minimized: Boolean;
    function Restore: Boolean; virtual;
    function SizeToggle(ToMaximize: Boolean): Boolean;

    property CaptionPanelSize: TPoint read GetCaptionPanelSize;
    property EffectiveWidth: Integer read GetEffectiveWidth
      write SetEffectiveWidth;
    property EffectiveHeight: Integer read GetEffectiveHeight
      write SetEffectiveHeight;
    property FloatingClientHeight: Integer read GetFloatingClientHeight
      write SetFloatingClientHeight;
    property FloatingClientWidth: Integer read GetFloatingClientWidth
      write SetFloatingClientWidth;
    property Toolbar: TCubxSkinToolbar read GetToolbar;
    property View: TCubxToolbarView read GetView;
  end;

  { Published mirror of TCubxCustomDockablePanel. }
  TCubxDockablePanel = class(TCubxCustomDockablePanel)
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property FloatingMode;
    property Font;
    property HideWhenInactive;
    property LastDock;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Resizable;
    property ShowHint;
    property TabOrder;
    property UseLastDock;
    property Visible;
    { NOTE: the legacy design also republishes OnCanResize — the property is not
      present in the ported ancestor chain (dropped). }
    { The base dockable window doesn't store the Width and Height, make sure
      it is stored (do not store the custom tool window's client size). }
    property Height stored True;
    property Width stored True;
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
    { TCubxCustomDockablePanel properties }
    property DefaultDockedSize;
    property FixedDockedSize;
    property Images;
    property Items;
    property Options;
    property ShowCaption;
    property ShowCaptionWhenDocked;
    property ShowVerticalCaption;
    property OnDrawCaptionPanel;
    property OnWindowStateChanged;
  end;

  { TCubxCustomSplitter }

  { A splitter bar between two controls inside a TCubxCustomMultiDock. It
    supports grip dragging, keyboard-free line rubber-band resizing and
    minimize/restore toggling. }
  TCubxCustomSplitter = class(TCustomControl)
  private
    FAutoCalcMaxSize: Boolean;
    FGripSize: Integer;
    FGripHotTrack: Boolean;
    FMouseSplitControl: TControl;
    FMouseActiveControl: TWinControl;
    FMouseBrush: TBrush;
    FMouseDownPos: TPoint;
    FMousePrevSplitControlSize: Integer;
    FMouseDownOnGrip: Boolean;
    FMouseOverGrip: Boolean;
    FMouseLineDC: HDC;
    FMouseLineVisible: Boolean;
    FMousePrevBrush: HBrush;
    FMoving: Boolean;
    FMinSize: Integer;
    FMaxSize: Integer;
    FNewSize: Integer;
    FOldSize: Integer;
    FOldKeyDown: TKeyEvent;
    FResizeStyle: TResizeStyle;
    FSplitLinePaintingPos: Integer;
    FOnDrawBackground: TCubxDrawEvent;
    FOnMoving: TCubxCanResizeEvent;
    FOnMoved: TNotifyEvent;
    function GetGripRect: TRect;
    function GetMinimized: Boolean;
    procedure SetGripSize(const Value: Integer);
    procedure SetMinSize(const Value: Integer);
    procedure UpdateControlSize(SplitControl: TControl);
    procedure MouseCalcSplitSize(X, Y: Integer; var NewSize, Split: Integer);
    procedure MouseAllocateLineDC;
    procedure MouseReleaseLineDC;
    procedure MouseDrawLine;
    procedure MouseFocusKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    function ValidateSplitControl: TControl;
    procedure CMMouseleave(var Message: TLMessage); message CM_MOUSELEAVE;
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd); message LM_ERASEBKGND;
  protected
    FRestorePos: Integer;
    procedure ChangeScale(M, D: Integer); override;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DoMoved; virtual;
    function DoMoving(var NewSize: Integer): Boolean; virtual;
    function IsVertical: Boolean;
    procedure MouseStopSizing; dynamic;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Paint; override;
    procedure RequestAlign; override;
    property AutoCalcMaxSize: Boolean read FAutoCalcMaxSize
      write FAutoCalcMaxSize default True;
    property Color default clNone;
    property GripSize: Integer read FGripSize write SetGripSize default 50;
    property GripHotTrack: Boolean read FGripHotTrack
      write FGripHotTrack default True;
    property MinSize: Integer read FMinSize write SetMinSize default 0;
    property ResizeStyle: TResizeStyle read FResizeStyle
      write FResizeStyle default rsUpdate;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
    property OnMoving: TCubxCanResizeEvent read FOnMoving write FOnMoving;
    property OnMoved: TNotifyEvent read FOnMoved write FOnMoved;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ChangeSplitControlSize(NewControlSize: Integer);
    procedure InvalidateGrip;
    procedure Minimize;
    procedure Restore;
    procedure Toggle;
    property GripRect: TRect read GetGripRect;
    property Minimized: Boolean read GetMinimized;
    property MouseOverGrip: Boolean read FMouseOverGrip;
    property Moving: Boolean read FMoving;
  published
    property Align default alLeft;
    property Width default 5;
  end;

  { Published mirror of TCubxCustomSplitter. }
  TCubxSplitter = class(TCubxCustomSplitter)
  published
    property Align;
    property Color;
    property Constraints;
    property ParentColor;
    property PopupMenu;
    property ShowHint;
    property Visible;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    { TCubxCustomSplitter properties }
    property AutoCalcMaxSize;
    property GripSize;
    property MinSize;
    property ResizeStyle;
    property OnDrawBackground;
    property OnMoving;
    property OnMoved;
  end;

{ ---------------------------------------------------------------------------
  NOTE: the legacy design exports two XP-style painters (SpDrawXPDockablePanel-
  TitleBar/Body). They are themed dispatchers; per the porting policy only
  the sknNone behaviour is kept, as local implementation painters.
  NOTE: the legacy design exports registry position helpers (SpTBReg*-
  LoadPositions/SavePositions); they would pull fcl-registry into the
  runtime library — dropped. The INI helpers arrive with the persistence
  pass.
}

{ Dockable-panel INI persistence wrappers: they run the Before/After hooks
  around the base CubxDock positions routines, so the MultiDock widths/
  heights and the Splitter restore positions are stored next to the
  dockable-window positions.
  NOTE: the legacy design registry variants are built on TRegistryIniFile,
  which FPC lacks outside fcl-registry; the base CubxRegLoadPositions/
  CubxRegSavePositions (raw Win32, in CubxDock) already cover the
  dockable-window positions — the panel-specific registry variants are
  dropped. }
procedure CubxDockPanelIniLoadPositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String); overload;
procedure CubxDockPanelIniLoadPositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String); overload;
procedure CubxDockPanelIniSavePositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String); overload;
procedure CubxDockPanelIniSavePositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String); overload;

implementation

const
  { Non-client hit-test codes for the panel split-resize edges. }
  HT_DP_SPLITRESIZELEFT = 86;
  HT_DP_SPLITRESIZERIGHT = 87;
  HT_DP_SPLITRESIZETOP = 88;
  HT_DP_SPLITRESIZEBOTTOM = 89;

  { Constants for the ini value names. Do not localize! }
  rvMultiDockWidth = 'MultiDockWidth';
  rvMultiDockHeight = 'MultiDockHeight';
  rvFloatingClientWidth = 'FloatingClientWidth';
  rvFloatingClientHeight = 'FloatingClientHeight';
  rvRestoreSize = 'RestoreSize';
  rvState = 'State';
  rvSplitterRestorePos = 'SplitterRestorePos';

type
  { Rule 34: cross-unit access to protected members — the ported units keep
    their own access classes implementation-local. }
  TCubxItemAccess = class(TCubxItem);
  TCubxWinControlAccess = class(TWinControl);
  TCubxCustomDockablePanelAccess = class(TCubxCustomDockablePanel);

{ ---------------------------------------------------------------------------
  Helpers
  --------------------------------------------------------------------------- }

{ Resizes an aligned control while fixing the align priority (z-order) and
  repositioning the siblings for right/bottom alignment. The legacy design
  framed this as a workaround for two Delphi align bugs; the logic is
  engine-independent (alignment is disabled and the siblings are moved
  explicitly), so it is ported as-is. }
procedure CubxResizeAlignedControl(W: TControl; NewSize: Integer;
  Splitter: TControl);
var
  I, Delta: Integer;
  PrevBounds: TRect;
  C: TControl;
begin
  case W.Align of
    alLeft:
      begin
        if Assigned(Splitter) then Splitter.BringToFront;
        W.SendToBack;
        W.Width := NewSize;
      end;
    alTop:
      begin
        if Assigned(Splitter) then Splitter.BringToFront;
        W.SendToBack;
        W.Height := NewSize;
      end;
    alRight:
      begin
        W.Parent.DisableAlign;
        if W is TCubxCustomMultiDock then
          TCubxCustomMultiDock(W).BeginUpdate;
        try
          if Assigned(Splitter) then Splitter.SendToBack;
          W.BringToFront;
          PrevBounds := W.BoundsRect;
          W.Width := NewSize;
          Delta := (PrevBounds.Right - PrevBounds.Left) - W.Width;

          { Move all children with the same alignment }
          for I := 0 to W.Parent.ControlCount - 1 do begin
            C := W.Parent.Controls[I];
            if C.Align = W.Align then
              if (C = Splitter) and (PrevBounds.Right - PrevBounds.Left = 0) then
                C.Left := C.Left + Delta - 1
              else
                if (C.Left < PrevBounds.Right) or
                   ((C = W) and (C.Left = PrevBounds.Right)) then
                  C.Left := C.Left + Delta;
          end;
        finally
          if W is TCubxCustomMultiDock then
            TCubxCustomMultiDock(W).EndUpdate;
          W.Parent.EnableAlign;
        end;
      end;
    alBottom:
      begin
        W.Parent.DisableAlign;
        if W is TCubxCustomMultiDock then
          TCubxCustomMultiDock(W).BeginUpdate;
        try
          if Assigned(Splitter) then Splitter.SendToBack;
          W.BringToFront;
          PrevBounds := W.BoundsRect;
          W.Height := NewSize;
          Delta := (PrevBounds.Bottom - PrevBounds.Top) - W.Height;

          { Move all children with the same alignment }
          for I := 0 to W.Parent.ControlCount - 1 do begin
            C := W.Parent.Controls[I];
            if C.Align = W.Align then
              if (C = Splitter) and (PrevBounds.Bottom - PrevBounds.Top = 0) then
                C.Top := C.Top + Delta - 1
              else
                if (C.Top < PrevBounds.Bottom) or
                   ((C = W) and (C.Top = PrevBounds.Bottom)) then
                  C.Top := C.Top + Delta;
          end;
        finally
          if W is TCubxCustomMultiDock then
            TCubxCustomMultiDock(W).EndUpdate;
          W.Parent.EnableAlign;
        end;
      end;
  end;
end;

{ Returns the splitter adjacent to the given dock. With Space = -1 it also
  matches a hidden splitter (used when a panel is docked on an empty dock). }
function CubxAdjacentSplitter(Dock: TCubxDock;
  Space: Integer = 1): TCubxCustomSplitter;
var
  I: Integer;
  P: TPoint;
  R: TRect;
  C: TControl;
begin
  Result := nil;

  { NOTE (engine workaround): under LCL the parent's TWinControl.Destroy
    clears its children's FParent (via Remove) before the owner frees the
    owned components, so during the form-teardown cascade a dock can still
    be alive with Parent = nil. The legacy design (VCL) never reaches this
    state because it frees owned components without that pre-pass. Bail out
    when there is no parent to scan. }
  if not Assigned(Dock.Parent) then
    Exit;

  P := Point(Dock.Left, Dock.Top);
  case Dock.Position of
    dpLeft: Inc(P.X, Dock.Width + Space);
    dpRight: Dec(P.X, Space);
    dpTop: Inc(P.Y, Dock.Height + Space);
    dpBottom: Dec(P.Y, Space);
  end;

  for I := 0 to Dock.Parent.ControlCount - 1 do begin
    C := Dock.Parent.Controls[I];
    R := C.BoundsRect;
    if (C.Align = Dock.Align) and (C is TCubxCustomSplitter) then begin
      { The splitter should be adjacent to the dock, or it is not visible
        and a panel is being docked on an empty dock. }
      if PtInRect(R, P) or (not C.Visible and (Space = -1)) then begin
        Result := TCubxCustomSplitter(C);
        Break;
      end;
    end;
  end;
end;

{ Returns a valid list of the MultiDocks where the panel can dock to. }
procedure CubxGetPanelMultiDockList(DP: TCubxCustomDockablePanel;
  var L: TList);

  procedure Recurse(const ParentCtl: TWinControl);
  var
    M: TCubxDock;
    I: Integer;
  begin
    { NOTE: the legacy design tests ParentCtl.Showing; LCL has no Showing
      property — IsVisible checks the parent chain, same semantics. }
    if DP.ContainsControl(ParentCtl) or not ParentCtl.IsVisible then Exit;

    for I := 0 to ParentCtl.ControlCount - 1 do
      if ParentCtl.Controls[I] is TCubxCustomMultiDock then begin
        M := TCubxCustomMultiDock(ParentCtl.Controls[I]);
        if (L.IndexOf(M) = -1) and M.Visible and M.AllowDrag and
           (M.Position in DP.DockableTo) then
          if DP.CurrentDock = M then
            L.Insert(0, M)  { CurrentDock gets priority }
          else
            L.Add(M);
      end
      else
        if (ParentCtl.Controls[I] is TWinControl) and
           not (ParentCtl.Controls[I] is TCubxDock) then
          Recurse(TWinControl(ParentCtl.Controls[I]));
  end;

var
  ParentForm: TCubxCustomForm;
  DockFormsList: TList;
  DockForms: TList;
  I, J: Integer;
begin
  L.Clear;
  ParentForm := CubxGetToolWindowParentForm(DP);
  DockFormsList := TList.Create;
  try
    DockForms := TCubxCustomDockablePanelAccess(DP).FDockForms;
    if Assigned(DockForms) then begin
      for I := 0 to Screen.CustomFormCount - 1 do begin
        J := DockForms.IndexOf(Screen.CustomForms[I]);
        if (J > -1) and (Pointer(DockForms[J]) <> Pointer(ParentForm)) then
          DockFormsList.Add(DockForms[J]);
      end;
    end;

    if Assigned(ParentForm) then
      DockFormsList.Insert(0, ParentForm);

    for I := 0 to DockFormsList.Count - 1 do
      Recurse(TWinControl(DockFormsList[I]));
  finally
    DockFormsList.Free;
  end;
end;

{ Returns the immediate resizable panel sibling of DP. }
function CubxImmediateResizableSibling(DP: TCubxCustomDockablePanel;
  ResizeType: TCubxDpResizeType; out IsAdjacent: Boolean
  ): TCubxCustomDockablePanel;

  function FindPrevSibling(L: TList;
    StartIndex: Integer): TCubxCustomDockablePanel;
  var
    J: Integer;
    LItem: TCubxCustomDockablePanel;
  begin
    Result := nil;
    if StartIndex > 0 then
      for J := StartIndex - 1 downto 0 do begin
        LItem := TCubxCustomDockablePanel(L[J]);
        if (LItem <> DP) and LItem.IsResizable then begin
          Result := LItem;
          IsAdjacent := J = StartIndex - 1;
          Break;
        end;
      end;
  end;

  function FindNextSibling(L: TList;
    StartIndex: Integer): TCubxCustomDockablePanel;
  var
    J: Integer;
    LItem: TCubxCustomDockablePanel;
  begin
    Result := nil;
    if StartIndex + 1 < L.Count then
      for J := StartIndex + 1 to L.Count - 1 do begin
        LItem := TCubxCustomDockablePanel(L[J]);
        if (LItem <> DP) and LItem.IsResizable then begin
          Result := LItem;
          IsAdjacent := J = StartIndex + 1;
          Break;
        end;
      end;
  end;

var
  I: Integer;
  MultiDock: TCubxCustomMultiDock;
  L: TList;
  DkPanel: TCubxCustomDockablePanel;
begin
  Result := nil;
  DkPanel := nil;
  IsAdjacent := False;
  if not (DP.CurrentDock is TCubxCustomMultiDock) then Exit;

  if DP.Docked then begin
    L := TList.Create;
    try
      MultiDock := TCubxCustomMultiDock(DP.CurrentDock);
      MultiDock.GetDockablePanelList(L);
      if L.Count <= 1 then Exit;

      { Resize only the immediate panel sibling — find DP on the list }
      for I := 0 to L.Count - 1 do
        if L[I] = Pointer(DP) then begin
          DkPanel := DP;
          Break;
        end;
      if not Assigned(DkPanel) then Exit;

      { Find the immediate resizable sibling }
      case ResizeType of
        dprtMinimizeOrRestore:
          begin
            { Search the prev sibling, if not found search the next }
            Result := FindPrevSibling(L, I);
            if not Assigned(Result) then
              Result := FindNextSibling(L, I);
          end;
        dprtAppendResize:
          begin
            { Search from the first item to the last }
            I := -1;
            Result := FindNextSibling(L, I);
          end;
      else
        { Search the next sibling, if not found search the prev }
        Result := FindNextSibling(L, I);
        if not Assigned(Result) then
          Result := FindPrevSibling(L, I);
      end;
    finally
      L.Free;
    end;
  end;
end;

{ Updates the panel DockPos on all the panels on the list. }
procedure CubxUpdatePanelDockPos(DPList: TList; IsVertical: Boolean);
var
  I, TotalDockPos: Integer;
  DP: TCubxCustomDockablePanel;
begin
  TotalDockPos := 0;
  for I := 0 to DPList.Count - 1 do begin
    DP := TCubxCustomDockablePanel(DPList[I]);
    DP.DockPos := TotalDockPos;
    if IsVertical then
      Inc(TotalDockPos, DP.Height)
    else
      Inc(TotalDockPos, DP.Width);
  end;
end;

{ Swaps the positions of two panels. }
procedure CubxSwapPanelPos(MultiDock: TCubxCustomMultiDock;
  DP1, DP2: TCubxCustomDockablePanel);
var
  L: TList;
  I, DP1Index, DP2Index: Integer;
  Temp: TCubxCustomDockablePanel;
begin
  L := TList.Create;
  MultiDock.BeginUpdate;
  try
    MultiDock.GetDockablePanelList(L);

    { Find the panels' indexes }
    DP1Index := -1;
    DP2Index := -1;
    for I := 0 to L.Count - 1 do begin
      Temp := TCubxCustomDockablePanel(L[I]);
      if Temp = DP1 then DP1Index := I;
      if Temp = DP2 then DP2Index := I;
      if (DP1Index > -1) and (DP2Index > -1) then Break;
    end;

    if (DP1Index > -1) and (DP2Index > -1) then begin
      { Swap the panels on the list }
      Temp := TCubxCustomDockablePanel(L[DP1Index]);
      L[DP1Index] := L[DP2Index];
      L[DP2Index] := Temp;
      { Adjust the dock positions }
      CubxUpdatePanelDockPos(L, MultiDock.IsVertical);
    end;
  finally
    MultiDock.EndUpdate;
    L.Free;
  end;
end;

{ Resizes DP (and its immediate resizable sibling) inside its MultiDock. }
function CubxResizePanel(DP: TCubxCustomDockablePanel; NewSize: Integer;
  ResizeType: TCubxDpResizeType = dprtManualResize): Boolean;
var
  PrevSize, Delta, MinSize: Integer;
  MultiDock: TCubxCustomMultiDock;
  DPSibling: TCubxCustomDockablePanel;
  IsDPSiblingAdjacent: Boolean;
begin
  Result := False;

  if DP.Docked then begin
    if not (DP.CurrentDock is TCubxCustomMultiDock) then Exit;

    MultiDock := TCubxCustomMultiDock(DP.CurrentDock);
    if MultiDock.ToolbarCount < 2 then Exit;

    MultiDock.BeginUpdate;
    try
      { Resize only the immediate panel sibling }
      DPSibling := CubxImmediateResizableSibling(DP, ResizeType,
        IsDPSiblingAdjacent);
      if Assigned(DPSibling) then begin
        case ResizeType of
          dprtAppendResize:
            begin
              { Resize the 1st panel }
              if MultiDock.IsVertical then
                DPSibling.Height := DPSibling.Height - NewSize
              else
                DPSibling.Width := DPSibling.Width - NewSize;
              MultiDock.UpdateDockablePanelsDockPos;
            end;
          dprtManualResize, dprtMinimizeOrRestore:
            begin
              if MultiDock.IsVertical then begin
                PrevSize := DP.Height;
                DP.Height := NewSize;
                Delta := DP.Height - PrevSize;
                DPSibling.Height := DPSibling.Height - Delta;
              end
              else begin
                PrevSize := DP.Width;
                DP.Width := NewSize;
                Delta := DP.Width - PrevSize;
                DPSibling.Width := DPSibling.Width - Delta;
              end;
              MultiDock.UpdateDockablePanelsDockPos;
            end;
          dprtSplitResize:
            begin
              if DPSibling.DockPos < DP.DockPos then
                Exit;

              if MultiDock.IsVertical then
                MinSize := DPSibling.MinClientHeight + (DP.DockedBorderSize * 2)
              else
                MinSize := DPSibling.MinClientWidth + (DP.DockedBorderSize * 2);
              { If DP can't be resized find another sibling }
              if not (csDesigning in MultiDock.ComponentState) and
                 DP.FixedDockedSize then begin
                if MultiDock.IsVertical then
                  Delta := NewSize - DP.Height
                else
                  Delta := NewSize - DP.Width;
                DP := DPSibling;
                { Use dprtMinimizeOrRestore as the ResizeType — we need to
                  find the previous panel in the list }
                DPSibling := CubxImmediateResizableSibling(DP,
                  dprtMinimizeOrRestore, IsDPSiblingAdjacent);
                { Make sure DPSibling index < DP index }
                if not Assigned(DPSibling) or
                   (DPSibling.DockPos > DP.DockPos) then
                  Exit;

                if MultiDock.IsVertical then begin
                  NewSize := DP.Height - Delta;
                  if (DPSibling.Height + Delta <
                      DPSibling.MinClientHeight + (DP.DockedBorderSize * 2)) or
                     (NewSize < DP.MinClientHeight +
                      (DP.DockedBorderSize * 2)) then
                    Exit;
                end
                else begin
                  NewSize := DP.Width - Delta;
                  if (DPSibling.Width + Delta <
                      DPSibling.MinClientWidth + (DP.DockedBorderSize * 2)) or
                     (NewSize < DP.MinClientWidth +
                      (DP.DockedBorderSize * 2)) then
                    Exit;
                end;
              end;

              { Resize the panel and its sibling }
              if MultiDock.IsVertical then begin
                if NewSize < MinSize then
                  NewSize := MinSize;
                PrevSize := DP.Height;
                Delta := NewSize - PrevSize;
                if DPSibling.Height - Delta < MinSize then begin
                  Delta := DPSibling.Height - MinSize;
                  if Delta <= 0 then Exit;
                  DP.Height := PrevSize + Delta;
                end
                else
                  DP.Height := NewSize;
                DPSibling.Height := DPSibling.Height - Delta;
              end
              else begin
                if NewSize < MinSize then
                  NewSize := MinSize;
                PrevSize := DP.Width;
                Delta := NewSize - PrevSize;
                if DPSibling.Width - Delta < MinSize then begin
                  Delta := DPSibling.Width - MinSize;
                  if Delta <= 0 then Exit;
                  DP.Width := PrevSize + Delta;
                end
                else
                  DP.Width := NewSize;
                DPSibling.Width := DPSibling.Width - Delta;
              end;
            end;
        end;

        Result := True;
      end;
    finally
      { Update the DockPos of all the panels, including the non-visible
        ones, even when DPSibling = nil }
      if ResizeType = dprtSplitResize then
        MultiDock.UpdateDockablePanelsDockPos;

      MultiDock.EndUpdate;

      { Resize the panel after it was appended }
      if ResizeType = dprtAppendResize then
        CubxResizePanel(DP, NewSize, dprtManualResize);
    end;
  end
  else begin
    { Not docked nor floating }
    DP.Width := NewSize;
  end;
end;

{ Returns the dock that is under the point, in screen coordinates. }
function CubxPtInMultiDock(P: TPoint;
  MultiDockList: TList): TCubxCustomMultiDock;
var
  I: Integer;
  MultiDock: TCubxCustomMultiDock;
  R: TRect;
const
  SnapBuffer = 24;
  MinDockSize = 4;
begin
  Result := nil;
  for I := 0 to MultiDockList.Count - 1 do
    if TControl(MultiDockList[I]) is TCubxCustomMultiDock then begin
      MultiDock := TCubxCustomMultiDock(MultiDockList[I]);
      GetWindowRect(MultiDock.Handle, R);

      { Ensure there is a minimum size for mouse sensibility }
      case MultiDock.Position of
        dpxTop:
          if (R.Bottom - R.Top) < MinDockSize then
            Inc(R.Bottom, SnapBuffer);
        dpxBottom:
          if (R.Bottom - R.Top) < MinDockSize then
            Dec(R.Top, SnapBuffer);
        dpxLeft:
          if (R.Right - R.Left) < MinDockSize then
            Inc(R.Right, SnapBuffer);
        dpxRight, dpxClient:
          if (R.Right - R.Left) < MinDockSize then
            Dec(R.Left, SnapBuffer);
      end;

      if PtInRect(R, P) then begin
        Result := MultiDock;
        Break;
      end;
    end;
end;

{ Returns a panel that is under the point, in screen coordinates. When
  OnlyOnTitleBar is true, only the panel's title bar area matches. }
function CubxPtInPanel(P: TPoint; MultiDock: TCubxCustomMultiDock;
  OnlyOnTitleBar: Boolean): TCubxCustomDockablePanel;
var
  I: Integer;
  DP: TCubxCustomDockablePanel;
  R: TRect;
begin
  Result := nil;
  for I := 0 to MultiDock.ToolbarCount - 1 do begin
    DP := TCubxCustomDockablePanel(MultiDock.Toolbars[I]);
    if OnlyOnTitleBar then begin
      if MultiDock.IsVertical then
        GetWindowRect(DP.FToolbar.Handle, R)
      else begin
        { When the panel is horizontal track 20 pixels from the left }
        R.TopLeft := DP.ClientToScreen(Point(0, 0));
        R.BottomRight := DP.ClientToScreen(Point(20, DP.ClientHeight));
      end;
    end
    else
      GetWindowRect(DP.Handle, R);

    if PtInRect(R, P) then begin
      Result := DP;
      Break;
    end;
  end;
end;

{ ---------------------------------------------------------------------------
  Dockable-panel painting helpers

  NOTE: the legacy design exports two XP-style painters that dispatch on the
  skin type; the port keeps them local (pass 8.5): the sknNone/sknWindows
  branches share one body and the sknSkin branch paints through the skin
  options. The legacy design's style-backend branches drop with that backend,
  and its IsActive/DPI parameters (unused in the ported bodies) are not
  ported - the painters take the control for the skin-type dispatch.
  --------------------------------------------------------------------------- }

procedure CubxDrawPanelTitleBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Vertical: Boolean);
begin
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone, sknWindows:
      begin
        // [Theme-Change]
        // When the XP theme is used just paint a gradient
        CubxGradientFill(ACanvas, ARect, CubxLighten(clBtnFace, 12),
          CubxLighten(clBtnFace, -12), not Vertical);
        DrawEdge(ACanvas.Handle, ARect, BDR_RAISEDINNER, BF_RECT);
      end;
    { NOTE: the legacy design's style-backend branch (themed title-bar paint)
      drops with that backend. }
    sknSkin:
      CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
        skncDockablePanelTitleBar, sknsNormal, True, True, Vertical);
  end;
end;

procedure CubxDrawPanelBody(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; IsFloating: Boolean);
var
  C: TColor;
begin
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone, sknWindows:
      begin
        C := ACanvas.Brush.Color;
        ACanvas.Brush.Color := CubxMixColors(clBtnFace, clWindow, 80);
        ACanvas.FillRect(ARect);
        if not IsFloating then begin
          ACanvas.Brush.Color := clBtnFace;
          ACanvas.FrameRect(ARect);
          InflateRect(ARect, -1, -1);  { do not scale }
          ACanvas.Brush.Color := clWhite;
          ACanvas.FrameRect(ARect);
        end;
        ACanvas.Brush.Color := C;
      end;
    { NOTE: the legacy design's style-backend branch (themed panel fill via
      the element fill color with a system-color fallback) drops with
      that backend. }
    sknSkin:
      CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
        skncDockablePanel, sknsNormal, True, not IsFloating);
  end;
end;

{ Sorts the dockable-panel list by EffectiveDockPos; used by
  GetDockablePanelList. }
function CubxCompareEffectiveDockPos(Item1, Item2: Pointer): Integer;
begin
  Result := TCubxCustomDockablePanel(Item1).EffectiveDockPos -
    TCubxCustomDockablePanel(Item2).EffectiveDockPos;
end;

constructor TCubxCustomMultiDock.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  inherited LimitToOneRow := True;
  FAutoSplitterVisibility := True;
  FLimitToOneRow := True;
  FPosition := dpxTop;
  SetPosition(dpxLeft);
  { Wire the base events to the MultiDock handlers: they show/hide the
    adjacent splitter (and deny non-panels for request-dock), then forward
    to the republished user events. NOTE: the @ is required — FPC needs an
    explicit method-pointer operator when assigning to an inherited event
    property (the legacy design's bare method name does not parse). }
  inherited OnInsertRemoveBar := @DoInsertRemoveBar;
  inherited OnRequestDock := @DoRequestDock;
end;

procedure TCubxCustomMultiDock.DoInsertRemoveBar(Sender: TObject;
  Inserting: Boolean; Bar: TCubxCustomDockableWindow);
var
  SpacingDelta: Integer;
  Splitter: TCubxCustomSplitter;
begin
  { Automatically show or hide the adjacent splitter when the MultiDock is
    empty. }
  if FAutoSplitterVisibility then begin
    if Inserting and (ToolbarCount = 1) then
      SpacingDelta := -1  { inserting on an empty dock }
    else
      SpacingDelta := 1;

    Splitter := GetAdjacentSplitter(SpacingDelta);

    if Assigned(Splitter) then begin
      if Inserting and (ToolbarCount = 1) then begin
        { Inserting on an empty dock: re-align the adjacent splitter. When
          the MultiDock has no size yet, the re-align is done by SetParent. }
        Splitter.Visible := True;
        if (IsVertical and (Width > 0)) or
           (not IsVertical and (Height > 0)) then
          InsertingOnEmptyDock(Splitter);
      end
      else begin
        if ToolbarCount = 0 then
          Splitter.Visible := False;
      end;
    end;
  end;

  if Assigned(FOnInsertRemoveBar) then
    FOnInsertRemoveBar(Sender, Inserting, Bar);
end;

procedure TCubxCustomMultiDock.DoRequestDock(Sender: TObject;
  Bar: TCubxCustomDockableWindow; var Accept: Boolean);
begin
  { Only dockable panels can dock on a MultiDock. }
  Accept := Assigned(Bar) and (Bar is TCubxCustomDockablePanel);
  if Accept then
    if Assigned(FOnRequestDock) then FOnRequestDock(Sender, Bar, Accept);
end;

procedure TCubxCustomMultiDock.AlignControls(AControl: TControl;
  var Rect: TRect);
begin
  inherited;
  if FPosition = dpxClient then
    UpdateDPLateralSize(Width, Height);
end;

procedure TCubxCustomMultiDock.GetDockablePanelList(DPList: TList);
var
  I: Integer;
begin
  DPList.Clear;
  for I := 0 to ToolbarCount - 1 do
    DPList.Add(Toolbars[I]);
  { Sort the list by dock position. }
  DPList.Sort(@CubxCompareEffectiveDockPos);
end;

function TCubxCustomMultiDock.GetAdjacentSplitter(
  SpacingDelta: Integer): TCubxCustomSplitter;
begin
  if Assigned(FLastSplitter) then
    Result := FLastSplitter
  else begin
    Result := CubxAdjacentSplitter(Self, SpacingDelta);
    if Result <> FLastSplitter then begin
      if Assigned(FLastSplitter) then
        FLastSplitter.RemoveFreeNotification(Self);
      FLastSplitter := Result;
      if Assigned(FLastSplitter) then
        FLastSplitter.FreeNotification(Self);
    end;
  end;
end;

procedure TCubxCustomMultiDock.GetDockablePanelDockIndex(DPList: TList;
  DP: TCubxCustomDockablePanel; out DPDockIndex: Integer);
var
  I: Integer;
begin
  DPDockIndex := -1;
  GetDockablePanelList(DPList);
  for I := 0 to DPList.Count - 1 do
    if DPList[I] = Pointer(DP) then begin
      DPDockIndex := I;
      Break;
    end;
end;

procedure TCubxCustomMultiDock.InsertingOnEmptyDock(Splitter: TControl);
begin
  { When a panel is docked on an empty right/bottom-aligned MultiDock that
    has an adjacent splitter, the splitter can be left on the wrong side of
    the MultiDock; re-align it after the MultiDock is resized. }
  if Assigned(Splitter) then begin
    Parent.DisableAlign;
    try
      case Splitter.Align of
        alTop:    Splitter.Top := Top + Height + 1;
        alBottom: Splitter.Top := Top - 1;
        alLeft:   Splitter.Left := Left + Width + 1;
        alRight:  Splitter.Left := Left - 1;
      end;
    finally
      Parent.EnableAlign;
    end;
  end;
end;

function TCubxCustomMultiDock.IsVertical: Boolean;
begin
  Result := not (Position in [dpxTop, dpxBottom]);
end;

procedure TCubxCustomMultiDock.Loaded;
var
  Splitter: TCubxCustomSplitter;
begin
  inherited;

  { Automatically hide the adjacent splitter when the MultiDock is empty. }
  if FAutoSplitterVisibility and (ToolbarCount = 0) then begin
    Splitter := GetAdjacentSplitter;
    if Assigned(Splitter) then
      Splitter.Visible := False;
  end;

  ArrangeToolbars;  { rearrange fixed-size panels when the form is loaded }
end;

procedure TCubxCustomMultiDock.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FLastSplitter) then
    FLastSplitter := nil;
end;

procedure TCubxCustomMultiDock.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited;
  if not (csLoading in ComponentState) then
    UpdateDPLateralSize(AWidth, AHeight);
end;

procedure TCubxCustomMultiDock.SetLimitToOneRow(const Value: Boolean);
begin
  { The MultiDock always keeps a single row; the setter ignores Value. }
  FLimitToOneRow := True;
end;

procedure TCubxCustomMultiDock.SetPosition(
  const Value: TCubxDockPanelPosition);
begin
  if FPosition <> Value then begin
    if ControlCount <> 0 then
      raise EInvalidOperation.Create(
        'Cannot change Position of a MultiDock if it already contains controls');
    FPosition := Value;
    case Value of
      dpxLeft:   inherited Position := dpLeft;
      dpxTop:    inherited Position := dpTop;
      dpxRight:  inherited Position := dpRight;
      dpxBottom: inherited Position := dpBottom;
      dpxClient:
        begin
          inherited Position := dpRight;
          Align := alClient;
        end;
    end;
    ArrangeToolbars;
  end;
end;

procedure TCubxCustomMultiDock.UpdateDockablePanelsDockPos;
{ Updates the panel DockPos on all the panels on the MultiDock. }
var
  L: TList;
begin
  L := TList.Create;
  BeginUpdate;
  try
    GetDockablePanelList(L);
    CubxUpdatePanelDockPos(L, IsVertical);
  finally
    EndUpdate;
    L.Free;
  end;
end;

procedure TCubxCustomMultiDock.UpdateDPLateralSize(AWidth, AHeight: Integer);
{ Updates the lateral size of all the panels relative to the MultiDock.
  NOTE: this causes flicker. }
var
  L: TList;
  I, Size: Integer;
  DP: TCubxCustomDockablePanel;
  IsDPSiblingAdjacent: Boolean;
begin
  L := TList.Create;
  try
    GetDockablePanelList(L);
    if L.Count = 0 then Exit;
    FUpdatingLateralSize := True;
    BeginUpdate;
    try
      Size := 0;
      if IsVertical then begin
        for I := 0 to L.Count - 1 do begin
          DP := TCubxCustomDockablePanel(L[I]);
          DP.Width := AWidth;    { update the lateral size }
          Inc(Size, DP.Height);  { total size of all the panels }
        end;
        { If the last panel is not resizable, fill the empty space. }
        if (Size < Height) or (Size > Height) then begin
          DP := TCubxCustomDockablePanel(L[L.Count - 1]);
          if not DP.IsResizable then begin
            { dprtMinimizeOrRestore finds the previous panel in the list. }
            DP := CubxImmediateResizableSibling(DP, dprtMinimizeOrRestore,
              IsDPSiblingAdjacent);
            if Assigned(DP) then
              DP.Height := DP.Height + (Height - Size);
          end;
          CubxUpdatePanelDockPos(L, IsVertical);
        end;
      end
      else begin
        for I := 0 to L.Count - 1 do begin
          DP := TCubxCustomDockablePanel(L[I]);
          DP.Height := AHeight;  { update the lateral size }
          Inc(Size, DP.Width);   { total size of all the panels }
        end;
        { If the last panel is not resizable, fill the empty space. }
        if (Size < Width) or (Size > Width) then begin
          DP := TCubxCustomDockablePanel(L[L.Count - 1]);
          if not DP.IsResizable then begin
            DP := CubxImmediateResizableSibling(DP, dprtMinimizeOrRestore,
              IsDPSiblingAdjacent);
            if Assigned(DP) then
              DP.Width := DP.Width + (Width - Size);
          end;
          CubxUpdatePanelDockPos(L, IsVertical);
        end;
      end;
    finally
      EndUpdate;
      FUpdatingLateralSize := False;
    end;
  finally
    L.Free;
  end;
end;

constructor TCubxDockablePanelButtonOptions.Create(AParent: TWinControl);
begin
  FDockablePanel := AParent as TCubxCustomDockablePanel;
  inherited Create(AParent);
  Maximize := False;
  Minimize := False;
  TitleBarMaxSize := 19;  { 96-DPI value; scaled in SetTitleBarMaxSize }
end;

procedure TCubxDockablePanelButtonOptions.ButtonsClick(Sender: TObject);
begin
  if Sender = MinimizeButton then
    FDockablePanel.SizeToggle(False)
  else if Sender = MaximizeButton then
    FDockablePanel.SizeToggle(True)
  else if Sender = CloseButton then
    { Close is protected on the dockable window; reach it through the
      panel access class (a sibling cast to a window access class is
      rejected by FPC). }
    TCubxCustomDockablePanelAccess(FDockablePanel).Close;
end;

procedure TCubxDockablePanelButtonOptions.CreateButtons;
begin
  { The options buttons live on the panel's own toolbar. }
  FToolbar := FDockablePanel.FToolbar;
  inherited;
end;

function TCubxDockablePanelButtonOptions.Restoring(
  B: TCubxSkinCustomItem): Boolean;
begin
  Result := False;
  if Assigned(FDockablePanel) then
    if B = MinimizeButton then
      Result := FDockablePanel.Minimized
    else
      if B = MaximizeButton then
        Result := FDockablePanel.Maximized;
end;

procedure TCubxDockablePanelButtonOptions.SetupButton(
  B: TCubxSkinCustomItem);
begin
  inherited;
  { 96-DPI value; the legacy design scales it in TCubxSkinToolbar.ChangeScale. }
  B.CustomWidth := CubxScaleDPI(15, CUBX_BASE_DPI,
    CubxGetControlDPI(FToolbar));
end;

constructor TCubxDockablePanelToolbar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  CompoundToolbar := True;
end;

function TCubxDockablePanelToolbar.CanItemClick(Item: TCubxItem;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer): Boolean;
var
  TransparentClick: Boolean;
  DP: TCubxCustomDockablePanel;
begin
  Result := True;

  { Move the DockablePanel if the toolbar client area or an item with
    the tbisClicksTransparent item style is clicked (like a LabelItem). }
  if Button = mbLeft then begin
    DP := GetParentDockablePanel;
    if Assigned(DP) and DP.IsMovable then begin
      if Assigned(Item) then
        TransparentClick := tbisClicksTransparent in
          TCubxItemAccess(Item).ItemStyle
      else
        TransparentClick := True;
      if TransparentClick then
        if ssDouble in Shift then
          TCubxCustomDockablePanelAccess(DP).DoubleClick
        else begin
          Result := False;
          SendMessage(DP.Handle, WM_NCLBUTTONDOWN, CUBX_HT_CUBXDOCK_BORDER, 0);
        end;
    end;
  end;
end;

function TCubxDockablePanelToolbar.GetItemsTextColor(
  State: TCubxSkinStatesType): TColor;
begin
  Result := CubxSkinManager.CurrentSkin.GetTextColor(Self,
    skncDockablePanelTitleBar, State);
end;

function TCubxDockablePanelToolbar.GetParentDockablePanel
  : TCubxCustomDockablePanel;
var
  P: TWinControl;
begin
  Result := nil;
  P := Parent;
  while Assigned(P) do
    if P is TCubxCustomDockablePanel then begin
      Result := P as TCubxCustomDockablePanel;
      Break;
    end
    else
      P := P.Parent;
end;

function TCubxDockablePanelToolbar.GetRightAlignMargin: Integer;
begin
  Result := PPIScale(4);
end;

constructor TCubxCustomDockablePanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  FLoadedDockPos := -1;
  FLoadedBarSize.cx := -1;
  FLoadedBarSize.cy := -1;

  Stretch := True;
  DragHandleStyle := dhNone;

  SetBounds(Left, Top, 160, 128);

  FPanel := TPanel.Create(Self);
  FPanel.Parent := Self;
  FPanel.Align := alTop;
  FPanel.BevelOuter := bvNone;

  FToolbarDock := TCubxSkinDock.Create(Self);
  FToolbarDock.Parent := FPanel;
  { Wire the dock events to the panel handlers. NOTE: the @ is required —
    FPC needs an explicit method-pointer operator here. }
  FToolbarDock.OnRequestDock := @DockRequestDock;
  FToolbarDock.OnDrawBackground := @DockDrawBackground;
  FToolbarDock.OnResize := @DockResize;

  FToolbar := TCubxDockablePanelToolbar.Create(Self);
  FToolbar.Parent := FToolbarDock;
  FToolbar.CurrentDock := FToolbarDock;
  FToolbar.Name := Name + 'Toolbar';
  FToolbar.Customizable := False;
  FToolbar.BorderStyle := bsNone;
  FToolbar.DockMode := dmCannotFloatOrChangeDocks;
  FToolbar.DragHandleStyle := dhNone;
  FToolbar.Options := FToolbar.Options + [tboNoAutoHint];
  FToolbar.Stretch := True;
  FToolbar.ShrinkMode := tbsmNone;
  FToolbar.ShowCaption := False;
  FToolbar.OnDrawBackground := @ToolbarDrawBackground;

  FOptions := TCubxDockablePanelButtonOptions.Create(Self);
  FOptions.CaptionLabel := Caption;

  inherited ShowCaption := False; { Republished — should always be False }
  FShowCaption := True;
  FShowCaptionWhenDocked := True;

  DockResize(FToolbarDock); { Adjust the toolbar dock resizing }
end;

destructor TCubxCustomDockablePanel.Destroy;
begin
  FOptions.Free;
  FToolbar.Free;
  FToolbarDock.Free;
  FPanel.Free;

  inherited;
  { NOTE: the legacy design also does FreeAndNil(FDockForms) after inherited
    (its Notification accesses FDockForms); the ported base
    TCubxCustomDockableWindow tracks the docked forms itself. }
end;

function TCubxCustomDockablePanel.CanSplitResize(
  EdgePosition: TCubxDockPosition): Boolean;
var
  M: TCubxCustomMultiDock;
  L: TList;
begin
  Result := Docked and HandleAllocated;

  if not Result then Exit;

  M := TCubxCustomMultiDock(CurrentDock);

  L := TList.Create;
  try
    M.GetDockablePanelList(L);

    if M.IsVertical then begin
      case EdgePosition of
        dpTop: Result := EffectiveDockPos > 0;
        dpBottom: Result := L[L.Count - 1] <> Pointer(Self);
      else
        Result := False;
      end;
    end
    else begin
      case EdgePosition of
        dpLeft: Result := EffectiveDockPos > 0;
        dpRight: Result := L[L.Count - 1] <> Pointer(Self);
      else
        Result := False;
      end;
    end;
  finally
    L.Free;
  end;
end;

procedure TCubxCustomDockablePanel.DockRequestDock(Sender: TObject;
  Bar: TCubxCustomDockableWindow; var Accept: Boolean);
begin
  Accept := False;
  if Assigned(FToolbar) then
    Accept := Bar = FToolbar;
end;

procedure TCubxCustomDockablePanel.DockResize(Sender: TObject);
var
  Border: TPoint;
begin
  if IsVerticalTitleBar then begin
    { If the panel is left/right aligned }
    if FPanel.Width <> FToolbarDock.Width then begin
      FPanel.Width := FToolbarDock.Width;
      if Floating and Assigned(Parent) then begin
        Border := GetFloatingBorderSize;
        Parent.Constraints.MinWidth := FPanel.Width + Border.X * 2;
        Parent.Constraints.MinHeight := 0;
      end;
    end;
    MinClientHeight := 0;
    if not Floating and not ShowCaptionWhenDocked then
      MinClientWidth := 1
    else
      MinClientWidth := FPanel.Width;
  end
  else begin
    if FPanel.Height <> FToolbarDock.Height then begin
      FPanel.Height := FToolbarDock.Height;
      if Floating and Assigned(Parent) then begin
        Border := GetFloatingBorderSize;
        Parent.Constraints.MinWidth := 0;
        Parent.Constraints.MinHeight := FPanel.Height + Border.Y * 2;
      end;
    end;
    MinClientWidth := 0;
    if not Floating and not ShowCaptionWhenDocked then
      MinClientHeight := 1
    else
      MinClientHeight := FPanel.Height;
  end;
end;

function TCubxCustomDockablePanel.InternalMaximize(Restore: Boolean): Boolean;
{ Resize the dockable panel to the maximum size, and minimize the rest of
  the panels. Horizontal resizing is not supported.
  NOTE: the previous sibling heights are stashed in the TList as PtrInt —
  FPC warns on direct Integer<->Pointer conversions. }
var
  I: Integer;
  L, PrevRestoreSize: TList;
  DP: TCubxCustomDockablePanel;
  MultiDock: TCubxCustomMultiDock;
begin
  Result := False;
  if not Docked or (CurrentDock.Position in [dpTop, dpBottom]) or
    (CurrentDock.ToolbarCount < 2) then Exit;
  MultiDock := TCubxCustomMultiDock(CurrentDock);

  L := TList.Create;
  PrevRestoreSize := TList.Create;
  MultiDock.BeginUpdate;
  try
    MultiDock.GetDockablePanelList(L);
    if Restore then begin
      { Restore the minimized DPs, from down-to-top }
      for I := L.Count - 1 downto 0 do begin
        if L[I] <> Pointer(Self) then begin
          DP := TCubxCustomDockablePanel(L[I]);
          if DP.Minimized then begin
            Height := Height - (DP.FState.RestoreSize - DP.Height);
            DP.Height := DP.FState.RestoreSize;
          end;
        end;
      end;
      { Restore the DP }
      FState.DockedState := wsNormal;
    end
    else begin
      { Remember the previous Height of the DPs }
      for I := 0 to L.Count - 1 do begin
        DP := TCubxCustomDockablePanel(L[I]);
        PrevRestoreSize.Add(Pointer(PtrInt(DP.Height)));
      end;
      { Minimize the siblings }
      for I := 0 to L.Count - 1 do begin
        if L[I] <> Pointer(Self) then begin
          DP := TCubxCustomDockablePanel(L[I]);
          if not DP.Minimized then begin
            DP.FState.RestoreSize := PtrInt(PrevRestoreSize[I]);
            DP.Height := DP.CaptionPanelSize.Y;
            DP.FState.DockedState := wsMinimized;
            DP.FState.MinimizedHeight := DP.Height;
            DP.FOptions.SetupButtonIcon(DP.FOptions.MinimizeButton);
            DP.FOptions.SetupButtonIcon(DP.FOptions.MaximizeButton);
          end;
        end;
      end;
      { Maximize the DP }
      Height := CurrentDock.Height;
      FState.DockedState := wsMaximized;
    end;

    FOptions.SetupButtonIcon(FOptions.MinimizeButton);
    FOptions.SetupButtonIcon(FOptions.MaximizeButton);
    MultiDock.UpdateDockablePanelsDockPos;
    Result := True;
  finally
    L.Free;
    PrevRestoreSize.Free;
    MultiDock.EndUpdate;
  end;
end;

procedure TCubxCustomDockablePanel.UpdateTitleBarRotation;
begin
  if not HandleAllocated then Exit;

  if FShowVerticalCaption and not (Floating or IsVertical) then begin
    if not IsVerticalTitleBar then begin
      { The dock doesn't allow us to change the position when there are
        docked toolbars, we have to undock the toolbar }
      FToolbar.Visible := False;
      FToolbar.Floating := True;
      FToolbarDock.Position := dpLeft;
      FPanel.Align := alLeft;
      FToolbar.CurrentDock := FToolbarDock;
      FToolbar.Visible := True;
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
        RDW_ALLCHILDREN or RDW_FRAME);
    end;
  end
  else begin
    if IsVerticalTitleBar then begin
      { The dock doesn't allow us to change the position when there are
        docked toolbars, we have to undock the toolbar }
      FToolbar.Visible := False;
      FToolbar.Floating := True;
      FToolbarDock.Position := dpTop;
      FPanel.Align := alTop;
      FToolbar.CurrentDock := FToolbarDock;
      FToolbar.Visible := True;
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
        RDW_ALLCHILDREN or RDW_FRAME);
    end;
  end;

  { Update the buttons glyphs }
  FOptions.SetupButtonIcon(FOptions.MinimizeButton);
  FOptions.SetupButtonIcon(FOptions.MaximizeButton);
end;

function TCubxCustomDockablePanel.GetCaptionPanelSize: TPoint;
begin
  Result := Point(FPanel.Width, FPanel.Height);
end;

function TCubxCustomDockablePanel.GetEffectiveHeight: Integer;
begin
  Result := Height;
end;

function TCubxCustomDockablePanel.GetEffectiveWidth: Integer;
begin
  Result := Width;
end;

function TCubxCustomDockablePanel.GetFloatingClientHeight: Integer;
begin
  if Docked then
    Result := FFloatingClientHeight
  else
    Result := ClientAreaHeight;
end;

function TCubxCustomDockablePanel.GetFloatingClientWidth: Integer;
begin
  if Docked then
    Result := FFloatingClientWidth
  else
    Result := ClientAreaWidth;
end;

function TCubxCustomDockablePanel.GetImages: TCustomImageList;
begin
  if Assigned(FToolbar) then
    Result := FToolbar.Images
  else
    Result := nil;
end;

function TCubxCustomDockablePanel.GetItems: TCubxItem;
begin
  { The toolbar editor designer will open the editable items and not the
    toolbar Items. }
  Result := Options.EditableItems;
end;

function TCubxCustomDockablePanel.GetRootItems: TCubxRootItem;
begin
  Result := FToolbar.Items;
end;

function TCubxCustomDockablePanel.GetToolbar: TCubxSkinToolbar;
begin
  Result := FToolbar;
end;

function TCubxCustomDockablePanel.GetView: TCubxToolbarView;
begin
  Result := FToolbar.View;
end;

procedure TCubxCustomDockablePanel.SetDefaultDockedSize(Value: Integer);
begin
  if FDefaultDockedSize <> Value then
    FDefaultDockedSize := Value;
end;

procedure TCubxCustomDockablePanel.SetEffectiveHeight(const Value: Integer);
begin
  if Docked and IsVertical then
    CubxResizePanel(Self, Value)
  else
    Height := Value;
end;

procedure TCubxCustomDockablePanel.SetEffectiveWidth(const Value: Integer);
begin
  if Docked and not IsVertical then
    CubxResizePanel(Self, Value)
  else
    Width := Value;
end;

procedure TCubxCustomDockablePanel.SetFloatingClientHeight(
  const Value: Integer);
begin
  if Docked then
    FFloatingClientHeight := Value
  else
    ClientAreaHeight := Value;
end;

procedure TCubxCustomDockablePanel.SetFloatingClientWidth(
  const Value: Integer);
begin
  if Docked then
    FFloatingClientWidth := Value
  else
    ClientAreaWidth := Value;
end;

procedure TCubxCustomDockablePanel.SetImages(const Value: TCustomImageList);
begin
  if Assigned(FToolbar) then
    FToolbar.Images := Value;
end;

procedure TCubxCustomDockablePanel.SetShowCaption(const Value: Boolean);
begin
  if FShowCaption <> Value then begin
    FShowCaption := Value;
    if not Docked then begin
      FPanel.Visible := Value;
      RedrawWindow(Parent.Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
        RDW_ALLCHILDREN or RDW_FRAME);
    end;
  end;
end;

procedure TCubxCustomDockablePanel.SetShowCaptionWhenDocked(
  const Value: Boolean);
begin
  if FShowCaptionWhenDocked <> Value then begin
    FShowCaptionWhenDocked := Value;
    if not Floating then begin
      FPanel.Visible := Value;
      DockResize(nil); { Resize and update MinClientWidth/Height }
      { The panel can't be hidden at design time; move it outside the
        client area instead. }
      if csDesigning in ComponentState then
        if Value then
          FPanel.Align := alTop
        else begin
          FPanel.Align := alNone;
          FPanel.Top := FPanel.Top - FPanel.Height - 60;
        end;
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
        RDW_ALLCHILDREN or RDW_FRAME);
    end;
  end;
end;

procedure TCubxCustomDockablePanel.SetShowVerticalCaption(
  const Value: Boolean);
begin
  if FShowVerticalCaption <> Value then begin
    FShowVerticalCaption := Value;
    UpdateTitleBarRotation;
  end;
end;

procedure TCubxCustomDockablePanel.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  if Assigned(FOptions) then
    FOptions.CaptionLabel := Caption;
end;

procedure TCubxCustomDockablePanel.WMNCCalcSize(var Message: TLMessage);
var
  P: PNCCalcSizeParams;
begin
  { Draw the caption bar borders on the NC area of the dockable panel;
    see DockDrawBackground. NOTE: the legacy design just sets Result := 0 and
    inflates; under the ported NC subclass the default calculation must be
    run here (same pattern as the base dockable window), so DefWindowProc
    is called and Result := 1 marks the calc as handled. wParam=0 sends
    are queries whose lParam is a POINT* — leave those alone. }
  Message.Result := 0;
  if Docked and (Message.WParam <> 0) then begin
    P := PNCCalcSizeParams(Message.LParam);
    if P <> nil then begin
      Windows.DefWindowProc(WindowHandle, WM_NCCALCSIZE, 1,
        Message.LParam);
      InflateRect(P^.rgrc[0], -DockedBorderSize, -DockedBorderSize);
      Message.Result := 1;
    end;
  end;
end;

procedure TCubxCustomDockablePanel.WMNCHitTest(var Message: TLMessage);
var
  P: TPoint;
  R: TRect;
begin
  inherited;

  if Docked then begin
    { Unpack the screen position from lParam: X in the low word, Y in the
      high word. }
    P.X := SmallInt(Message.LParam and $FFFF);
    P.Y := SmallInt((Message.LParam shr 16) and $FFFF);
    GetWindowRect(Handle, R);

    if IsVertical then begin
      if (P.Y >= R.Bottom - DockedBorderSize) and CanSplitResize(dpBottom) then
        Message.Result := HT_DP_SPLITRESIZEBOTTOM
      else
        if (P.Y <= R.Top + DockedBorderSize) and CanSplitResize(dpTop) then
          Message.Result := HT_DP_SPLITRESIZETOP;
    end
    else begin
      if (P.X >= R.Right - DockedBorderSize) and CanSplitResize(dpRight) then
        Message.Result := HT_DP_SPLITRESIZERIGHT
      else
        if (P.X <= R.Left + DockedBorderSize) and CanSplitResize(dpLeft) then
          Message.Result := HT_DP_SPLITRESIZELEFT;
    end;
  end;
end;

procedure TCubxCustomDockablePanel.WMNCLButtonDown(var Message: TLMessage);
var
  OldCursor: HCURSOR;
begin
  if Integer(Message.WParam) in
    [HT_DP_SPLITRESIZELEFT..HT_DP_SPLITRESIZEBOTTOM] then
    BeginSplitResizing(Integer(Message.WParam))
  else
    if (Integer(Message.WParam) = CUBX_HT_CUBXDOCK_BORDER) and IsMovable then begin
      FIsDockedMoving := True;
      { NOTE: the cursor calls are qualified — inside a TControl descendant
        the unqualified names resolve to the LCL Cursor property methods,
        not to the Win32 API. }
      OldCursor := Windows.SetCursor(LoadCursor(0, IDC_SIZEALL));
      try
        { To prevent resizing when clicking on the caption panel: instead
          of calling inherited, call BeginDockedMoving, which mimics the
          dockable window's BeginMoving. The new method only changes
          position and dock/floating state; it won't resize the DP. }
        BeginDockedMoving;
      finally
        Windows.SetCursor(OldCursor);
        FIsDockedMoving := False;
      end;
    end
    else
      inherited;
end;

procedure TCubxCustomDockablePanel.WMSetCursor(var Message: TLMessage);
var
  HitTest: Integer;
begin
  { The cursor window is wParam and the hit-test code is the low word of
    lParam (same unpacking as the base handler). }
  HitTest := SmallInt(Message.LParam and $FFFF);
  if Docked and CurrentDock.AllowDrag and
    (HWND(Message.WParam) = WindowHandle) then begin
    case HitTest of
      HT_DP_SPLITRESIZELEFT, HT_DP_SPLITRESIZERIGHT:
        begin
          Windows.SetCursor(LoadCursor(0, IDC_SIZEWE));
          Message.Result := 1;
          Exit;
        end;
      HT_DP_SPLITRESIZETOP, HT_DP_SPLITRESIZEBOTTOM:
        begin
          Windows.SetCursor(LoadCursor(0, IDC_SIZENS));
          Message.Result := 1;
          Exit;
        end;
    end;
  end;

  inherited;
end;

procedure TCubxCustomDockablePanel.ChangeScale(M, D: Integer);
begin
  { Scaling is done by the MultiDock and by the floating form when the DP
    is undocked }
  BeginUpdate;
  try
    inherited;
  finally
    EndUpdate;
  end;
  DockResize(nil); { Update MinClientWidth/Height with the scaled FPanel }

  { NOTE: the legacy design also scaled FFloatingClientHeight/Width here; the
    port does not — they are scaled by the floating form. }
end;

procedure TCubxCustomDockablePanel.CreateParams(
  var Params: TCreateParams);
begin
  inherited CreateParams(Params);

  if not (csDesigning in ComponentState) then
    Params.Style := Params.Style or WS_CLIPCHILDREN;
end;

procedure TCubxCustomDockablePanel.Loaded;
var
  I: Integer;
  C: TControl;
  DesignerRootItem: TCubxItem;
begin
  inherited;

  { The parent of a TCubxControlItem's Control should be the toolbar, not
    Self (as set in GetChildren for the DFM streaming). }
  DesignerRootItem := GetItems;
  for I := 0 to DesignerRootItem.Count - 1 do
    if DesignerRootItem[I] is TCubxControlItem then begin
      C := TCubxControlItem(DesignerRootItem[I]).Control;
      if Assigned(C) and (C.Parent <> FToolbar) then
        C.Parent := FToolbar;
    end;
end;

procedure TCubxCustomDockablePanel.SetParent(AParent: TWinControl);
var
  ToDock, ToFloating, ToEmptyMultiDock, WasMinimized, DockingByCode: Boolean;
  PrevSize: TSize;
  D: TCubxDock;
  Splitter: TCubxCustomSplitter;
  Border: TPoint;
begin
  if not (csDestroying in ComponentState) and Assigned(Parent) and
    Assigned(AParent) and
    not ((csLoading in ComponentState) and (AParent = Parent)) then
  begin
    ToDock := AParent is TCubxDock;
    ToFloating := AParent is TCubxSkinFloatingWindowParent;
    ToEmptyMultiDock := False;
    WasMinimized := Minimized;
    DockingByCode := DockPos < 0;

    if ToDock then
      FPanel.Visible := FShowCaptionWhenDocked
    else
      FPanel.Visible := FShowCaption;

    PrevSize.cx := ClientAreaWidth;
    PrevSize.cy := ClientAreaHeight;

    if Floating then begin
      FFloatingClientWidth := PrevSize.cx;
      FFloatingClientHeight := PrevSize.cy;
    end;

    if ToDock then begin
      { When a floating DP is re-docked, the DP width should be the same
        as the rest of the DPs that are present on the MultiDock. If the
        MultiDock is empty then the size should be DefaultDockedSize, and
        if DefaultDockedSize is 0, use the previous size. }
      D := TCubxDock(AParent);
      if D is TCubxCustomMultiDock then begin
        ToEmptyMultiDock := D.ToolbarCount = 0;
        if D.Position in [dpLeft, dpRight] then begin
          if ToEmptyMultiDock then begin
            if FDefaultDockedSize > 0 then
              EffectiveWidth := FDefaultDockedSize;
          end
          else begin
            if not Docked then { If it's not docked, compute the borders }
              EffectiveWidth := D.ClientWidth - (DockedBorderSize * 2)
            else
              EffectiveWidth := D.ClientWidth;
            { Append the DP to the bottom if it's being docked by code }
            if DockingByCode then begin
              DockPos := D.ClientHeight;
              TCubxCustomMultiDock(D).UpdateDockablePanelsDockPos;
            end;
          end;
        end
        else begin
          if ToEmptyMultiDock then begin
            if FDefaultDockedSize > 0 then
              EffectiveHeight := FDefaultDockedSize;
          end
          else begin
            if not Docked then { If it's not docked, compute the borders }
              EffectiveHeight := D.ClientHeight - (DockedBorderSize * 2)
            else
              EffectiveHeight := D.ClientHeight;
            { Append the DP to the bottom if it's being docked by code }
            if DockingByCode then begin
              DockPos := D.ClientWidth;
              TCubxCustomMultiDock(D).UpdateDockablePanelsDockPos;
            end;
          end;
        end;
      end;
    end;

    inherited;

    if ToEmptyMultiDock then begin
      Splitter := TCubxCustomMultiDock(AParent).GetAdjacentSplitter;
      if Assigned(Splitter) then
        { Re-align the adjacent splitter }
        TCubxCustomMultiDock(AParent).InsertingOnEmptyDock(Splitter);
    end
    else
      if ToDock and DockingByCode then begin
        D := TCubxDock(AParent);
        if D is TCubxCustomMultiDock then
          if D.Position in [dpLeft, dpRight] then
            CubxResizePanel(Self, PrevSize.cy, dprtAppendResize)
          else
            CubxResizePanel(Self, PrevSize.cx, dprtAppendResize);
      end
      else
        if ToFloating then begin
          { Remember the previous floating size }
          if FFloatingClientWidth > 0 then
            ClientAreaWidth := FFloatingClientWidth
          else
            ClientAreaWidth := PrevSize.cx;
          { If the previous floating size is not valid and the DP was
            minimized when it was undocked, then use the Restore size. }
          if FFloatingClientHeight > 0 then
            ClientAreaHeight := FFloatingClientHeight
          else
            if WasMinimized then
              ClientAreaHeight := FState.RestoreSize
            else
              ClientAreaHeight := PrevSize.cy;

          if Assigned(Parent) and
            (Parent is TCubxSkinFloatingWindowParent) then begin
            Border := GetFloatingBorderSize;
            Parent.Constraints.MinHeight :=
              FPanel.Height + Border.Y * 2;
            TCubxSkinFloatingWindowParent(Parent).CloseOnAltF4 := True;
          end;
        end;

    UpdateTitleBarRotation; { Update the rotation of the title bar }
  end
  else
    inherited;
end;

procedure TCubxCustomDockablePanel.BeginDockedMoving;

  function DockDPOnMultiDock(DockList: TList; CursorPos: TPoint): Boolean;
  var
    MultiDock: TCubxCustomMultiDock;
    DP: TCubxCustomDockablePanel;
  begin
    Result := False;
    MultiDock := CubxPtInMultiDock(CursorPos, DockList);
    if Assigned(MultiDock) then begin
      Result := True;
      MultiDock.DoRequestDock(MultiDock, Self, Result);
    end;

    if Result then begin
      { Dock the DP if the cursor is over a valid dock }
      DP := CubxPtInPanel(CursorPos, MultiDock, False);
      if Assigned(DP) then begin
        if MultiDock.IsVertical then
          DockPos := DP.EffectiveDockPos + (DP.Height) div 2
        else
          DockPos := DP.EffectiveDockPos + (DP.Width) div 2;
      end;
      CurrentDock := MultiDock;
      MultiDock.ArrangeToolbars; { Needed to rearrange fixed sized DPs }
    end;
  end;

  procedure MouseMoved(DockList: TList; ClientClickPos: TPoint;
    OldCursor: HCURSOR; PreventDocking: Boolean; var OldCursorPos: TPoint);
  var
    CursorPos, Delta: TPoint;
    R, TitleBarR, FloatR1, FloatR2: TRect;
    MultiDock: TCubxCustomMultiDock;
    DP: TCubxCustomDockablePanel;
    Border: TPoint;
    FloatingW: Integer;
  begin
    GetCursorPos(CursorPos);
    if (CursorPos.X = OldCursorPos.X) and (CursorPos.Y = OldCursorPos.Y) then
      Exit;

    Windows.SetCursor(OldCursor);

    if Docked and (CurrentDock is TCubxCustomMultiDock) then begin
      GetWindowRect(CurrentDock.Handle, R);
      if PtInRect(R, CursorPos) then begin
        MultiDock := TCubxCustomMultiDock(CurrentDock);
        DP := CubxPtInPanel(CursorPos, MultiDock, True);
        if Assigned(DP) then begin
          { The cursor is over another dockable window; swap the positions }
          CubxSwapPanelPos(MultiDock, Self, DP);
        end;
      end
      else begin
        { Change the cursor if it can't float }
        if DockMode = dmCanFloat then begin
          { The cursor is outside the dock; make the DP float. Position the
            DP at the center of the clicked point. }
          if FFloatingClientWidth > 0 then
            FloatingW := FFloatingClientWidth
          else
            FloatingW := ClientAreaWidth;
          FloatingPosition := Point(CursorPos.X - (FloatingW div 2),
            CursorPos.Y - 10);
          Floating := True;
          MoveOnScreen(True);
        end
        else begin
          Windows.SetCursor(LoadCursor(0, IDC_NO));
          if DockMode = dmCannotFloat then
            { The DP can't float, but it can be re-docked on a different
              MultiDock }
            DockDPOnMultiDock(DockList, CursorPos);
        end;
      end;
      OldCursorPos := CursorPos;
    end
    else
      if Floating then
        if DockMode <> dmCanFloat then
          Windows.SetCursor(LoadCursor(0, IDC_NO))
        else begin
          { Clip the point so it doesn't get dragged under the taskbar }
          R := CubxGetRectOfMonitorContainingPoint(CursorPos, True);
          if CursorPos.X < R.Left then CursorPos.X := R.Left;
          if CursorPos.X > R.Right then CursorPos.X := R.Right;
          if CursorPos.Y < R.Top then CursorPos.Y := R.Top;
          if CursorPos.Y > R.Bottom then CursorPos.Y := R.Bottom;

          { Try to dock it on a MultiDock }
          if not PreventDocking and DockDPOnMultiDock(DockList, CursorPos) then
            OldCursorPos := CursorPos
          else begin
            Delta.X := CursorPos.X - OldCursorPos.X;
            Delta.Y := CursorPos.Y - OldCursorPos.Y;

            { Make sure the title bar is still accessible if it's dragged
              almost completely off the screen, so it can be dragged back. }
            GetWindowRect(FToolbar.Handle, TitleBarR);
            Types.OffsetRect(TitleBarR, Delta.X, Delta.Y);
            Border := GetFloatingBorderSize;
            InflateRect(TitleBarR, -Border.X, -Border.Y);
            if TitleBarR.Right < R.Left then Delta.X := 0;
            if TitleBarR.Left > R.Right then Delta.X := 0;
            if TitleBarR.Bottom < R.Top then Delta.Y := 0;
            if TitleBarR.Top > R.Bottom then Delta.Y := 0;

            { Move the floating DP if it's still floating }
            GetWindowRect(Parent.Handle, FloatR1);
            FloatingPosition := Point(Parent.Left + Delta.X,
              Parent.Top + Delta.Y);
            GetWindowRect(Parent.Handle, FloatR2);

            { Don't change OldCursorPos if the floating DP wasn't moved }
            if not Types.EqualRect(FloatR1, FloatR2) then begin
              if FloatR1.Left <> FloatR2.Left then
                OldCursorPos.X := CursorPos.X;
              if FloatR1.Top <> FloatR2.Top then
                OldCursorPos.Y := CursorPos.Y;
            end;
          end;
        end;
  end;

var
  L: TList;
  ClientClickPos, OldCursorPos: TPoint;
  OldCursor: HCURSOR;
  PreventDocking: Boolean;
  { NOTE: Windows.TMsg is qualified — LCLType re-declares its own TMsg/tagMSG
    record, which would shadow the Windows one the message API expects. }
  Msg: Windows.TMsg;
begin
  L := TList.Create;
  FIsDockedMoving := True;
  try
    OldCursor := Windows.GetCursor; { Save the original mouse cursor }

    CubxGetPanelMultiDockList(Self, L);

    SetCapture(Handle);
    GetCursorPos(OldCursorPos);
    ClientClickPos := ScreenToClient(OldCursorPos);
    PreventDocking := GetKeyState(VK_CONTROL) < 0;

    { NOTE: the legacy design's -1 branch (GetMessage error) never fires in
      FPC — the Windows unit declares GetMessage as returning BOOL, so the
      error value -1 arrives as True. The WM_QUIT branch (0) works. }
    while GetCapture = Handle do begin
      case Integer(GetMessage(Msg, 0, 0, 0)) of
        -1: Break; { if GetMessage failed }
        0: begin
             { Repost WM_QUIT messages }
             PostQuitMessage(Integer(Msg.WParam));
             Break;
           end;
      end;
      case Msg.Message of
        WM_KEYDOWN, WM_KEYUP:
          if (Msg.WParam = VK_CONTROL) and
            (PreventDocking <> (Msg.Message = WM_KEYDOWN)) then begin
            PreventDocking := Msg.Message = WM_KEYDOWN;
            MouseMoved(L, ClientClickPos, OldCursor, PreventDocking,
              OldCursorPos);
          end
          else
            if Msg.WParam = VK_ESCAPE then Break;
        WM_MOUSEMOVE:
          MouseMoved(L, ClientClickPos, OldCursor, PreventDocking,
            OldCursorPos);
        WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
          Break;
        WM_LBUTTONUP:
          Break;
        WM_RBUTTONDOWN..WM_MBUTTONDBLCLK: ;
      else
        TranslateMessage(Msg);
        DispatchMessage(Msg);
      end;
    end;

  finally
    if GetCapture = Handle then
      ReleaseCapture;
    FIsDockedMoving := False;
    L.Free;
  end;
end;

procedure TCubxCustomDockablePanel.BeginSplitResizing(HitTest: Integer);

  procedure MouseMoved(DP: TCubxCustomDockablePanel;
    VerticalSplitting: Boolean; OldCursorPos: TPoint; OldSize: Integer);
  var
    CursorPos: TPoint;
    Delta: Integer;
  begin
    GetCursorPos(CursorPos);
    if VerticalSplitting then
      Delta := CursorPos.Y - OldCursorPos.Y
    else
      Delta := CursorPos.X - OldCursorPos.X;
    CubxResizePanel(DP, OldSize + Delta, dprtSplitResize);
  end;

var
  M: TCubxCustomMultiDock;
  L: TList;
  VerticalSplitting: Boolean;
  OldSize, DockIndex: Integer;
  OldCursorPos: TPoint;
  Msg: Windows.TMsg;  { see the TMsg note in BeginDockedMoving }
  EffectivePanel: TCubxCustomDockablePanel;
  Form: TCustomForm;
begin
  if not (CurrentDock is TCubxCustomMultiDock) then Exit;
  M := TCubxCustomMultiDock(CurrentDock);

  { Get the EffectivePanel }
  EffectivePanel := Self;
  VerticalSplitting := False;
  case HitTest of
    HT_DP_SPLITRESIZELEFT, HT_DP_SPLITRESIZETOP:
      begin
        { If we are grabbing the left or top side of the DP, the
          EffectivePanel should be the previous sibling }
        L := TList.Create;
        try
          M.GetDockablePanelDockIndex(L, Self, DockIndex);
          if DockIndex > 0 then
            EffectivePanel := TCubxCustomDockablePanel(L[DockIndex - 1]);
          if HitTest = HT_DP_SPLITRESIZETOP then
            VerticalSplitting := True;
        finally
          L.Free;
        end;
      end;
    HT_DP_SPLITRESIZEBOTTOM: VerticalSplitting := True;
    HT_DP_SPLITRESIZERIGHT: VerticalSplitting := False;
  end;

  try
    SetCapture(Handle);
    GetCursorPos(OldCursorPos);
    if VerticalSplitting then
      OldSize := EffectivePanel.Height
    else
      OldSize := EffectivePanel.Width;

    { NOTE: see the GetMessage BOOL note in BeginDockedMoving. }
    while GetCapture = Handle do begin
      case Integer(GetMessage(Msg, 0, 0, 0)) of
        -1: Break; { if GetMessage failed }
        0: begin
             { Repost WM_QUIT messages }
             PostQuitMessage(Integer(Msg.WParam));
             Break;
           end;
      end;
      case Msg.Message of
        WM_KEYDOWN, WM_KEYUP:
          if Msg.WParam = VK_ESCAPE then Break;
        WM_MOUSEMOVE:
          MouseMoved(EffectivePanel, VerticalSplitting, OldCursorPos,
            OldSize);
        WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
          Break;
        WM_LBUTTONUP:
          Break;
        WM_RBUTTONDOWN..WM_MBUTTONDBLCLK: ;
      else
        TranslateMessage(Msg);
        DispatchMessage(Msg);
      end;
    end;

  finally
    if GetCapture = Handle then
      ReleaseCapture;
    if csDesigning in ComponentState then begin
      Form := GetParentForm(Self);
      if (Form <> nil) and (Form.Designer <> nil) then
        Form.Designer.Modified;
    end;
  end;
end;

procedure TCubxCustomDockablePanel.ConstrainedResize(var MinWidth, MinHeight,
  MaxWidth, MaxHeight: TConstraintSize);
var
  Sz: TPoint;
  M: TCubxCustomMultiDock;
begin
  Sz := CalcNCSizes;

  if MinClientWidth > 0 then MinWidth := MinClientWidth + Sz.X;
  if MinClientHeight > 0 then MinHeight := MinClientHeight + Sz.Y;
  if MaxClientWidth > 0 then MaxWidth := MaxClientWidth + Sz.X;
  if MaxClientHeight > 0 then MaxHeight := MaxClientHeight + Sz.Y;

  { Disallow lateral width changes when the DP is docked }
  if Docked then begin
    M := TCubxCustomMultiDock(CurrentDock);
    if M.IsVertical then begin
      if not M.UpdatingLateralSize then
        MinWidth := Width;
      if FFixedDockedSize and not FIsManualSizing and
        not (csDesigning in ComponentState) and
        not M.ReadingPositionData then begin
        MinHeight := Height;
        MaxHeight := Height;
      end;
    end
    else begin
      if not M.UpdatingLateralSize then
        MinHeight := Height;
      if FFixedDockedSize and not FIsManualSizing and
        not (csDesigning in ComponentState) and
        not M.ReadingPositionData then begin
        MinWidth := Width;
        MaxWidth := Width;
      end;
    end;
  end;
end;

procedure TCubxCustomDockablePanel.DoWindowStateChanged(
  AWindowState: TWindowState);
begin
  if Assigned(FOnWindowStateChanged) then
    FOnWindowStateChanged(Self, AWindowState);
end;

procedure TCubxCustomDockablePanel.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  { Don't let the DP be dragged by the client area; override the dockable
    window's MouseDown. }
  if (Button <> mbLeft) or not IsMovable then
    inherited
  else
    if Assigned(OnMouseDown) then OnMouseDown(Self, Button, Shift, X, Y);
end;

procedure TCubxCustomDockablePanel.Resize;
var
  TotalBorderSize: Integer;
begin
  inherited;

  if Floating and Assigned(Parent) then begin
    { When floating, the caption panel is always horizontal. Make sure the
      floating form constraints take the borders and the close button into
      account. NOTE: the legacy design's PPIScale(20) is CubxScaleDPI here. }
    TotalBorderSize := GetFloatingBorderSize.Y * 2;
    Parent.Constraints.MinWidth :=
      CubxScaleDPI(20, 96, CubxGetControlDPI(Self)) + TotalBorderSize;
    Parent.Constraints.MinHeight := MinClientHeight + TotalBorderSize;
    if (FState.DockedState = wsMinimized) and
      (Parent.ClientHeight > MinClientHeight) then begin
      FState.DockedState := wsNormal;
      FOptions.SetupButtonIcon(FOptions.MinimizeButton);
    end;
  end
  else begin
    { NOTE: the Height comparison is the port's LCL accommodation — see
      TCubxDockStateRec.MinimizedHeight. The legacy design clears the state on
      any Resize with ClientHeight > MinClientHeight; under VCL that only
      happens on real size changes, under LCL also on plain repositions. }
    if (FState.DockedState = wsMinimized) and
      (ClientHeight > MinClientHeight) and
      (Height <> FState.MinimizedHeight) then begin
      FState.DockedState := wsNormal;
      FOptions.SetupButtonIcon(FOptions.MinimizeButton);
    end;
  end;
end;

procedure TCubxCustomDockablePanel.DoDrawCaptionPanel(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawCaptionPanel) then
    FOnDrawCaptionPanel(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxCustomDockablePanel.DockDrawBackground(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
var
  DefaultPainting: Boolean;
begin
  if PaintStage = pstPrePaint then begin
    PaintDefault := False;

    if Docked and not Floating then begin
      { When the DP is docked, it draws the caption bar borders on the NC
        area of the dockable panel (see InternalDrawBackground). Map left,
        top and right from client to parent; the bottom stays the same:
        DDDDDDDDDDDDDDDDDDDDDDDDDDD
        DTTTTTTTTTTTTTTTTTTTTTTTTTD
        DT                       TD
        DT                       TD
        DTTTTTTTTTTTTTTTTTTTTTTTTTD
        DDDDDDDDDDDDDDDDDDDDDDDDDDD }
      if IsVerticalTitleBar then begin
        InflateRect(ARect, 0, DockedBorderSize);
        ARect.Left := ARect.Left - DockedBorderSize;
      end
      else begin
        InflateRect(ARect, DockedBorderSize, 0);
        ARect.Top := ARect.Top - DockedBorderSize;
      end;
    end;

    DefaultPainting := True;
    DoDrawCaptionPanel(ACanvas, ARect, pstPrePaint, DefaultPainting);
    { NOTE: the legacy design's XP painter also took IsActive/CurrentPPI; the
      ported painter takes the control for the skin-type dispatch and
      drops the unused parameters. }
    if DefaultPainting then
      CubxDrawPanelTitleBar(Self, ACanvas, ARect, IsVerticalTitleBar);
    DefaultPainting := True;
    DoDrawCaptionPanel(ACanvas, ARect, pstPostPaint, DefaultPainting);
  end;
end;

procedure TCubxCustomDockablePanel.ToolbarDrawBackground(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  { Let the background be painted by the dock }
  if PaintStage = pstPrePaint then
    PaintDefault := False;
end;

procedure TCubxCustomDockablePanel.InternalDrawBackground(ACanvas: TCanvas;
  ARect: TRect; PaintOnNCArea: Boolean; PaintBorders: Boolean);
var
  DefaultPainting: Boolean;
begin
  if Color = clNone then
    CubxDrawPanelBody(Self, ACanvas, ARect, Floating)
  else begin
    ACanvas.Brush.Color := Color;
    ACanvas.FillRect(ARect);
  end;

  if PaintOnNCArea and FPanel.Visible then begin
    { Draw the caption bar borders on the NC area of the embedded dock;
      see DockDrawBackground. }
    if IsVerticalTitleBar then
      ARect.Right := ARect.Left + CaptionPanelSize.X + DockedBorderSize
    else
      ARect.Bottom := ARect.Top + CaptionPanelSize.Y + DockedBorderSize;

    DefaultPainting := True;
    DoDrawCaptionPanel(ACanvas, ARect, pstPrePaint, DefaultPainting);
    if DefaultPainting then
      CubxDrawPanelTitleBar(Self, ACanvas, ARect, IsVerticalTitleBar);
    DefaultPainting := True;
    DoDrawCaptionPanel(ACanvas, ARect, pstPostPaint, DefaultPainting);
  end;
end;

procedure TCubxCustomDockablePanel.GetChildren(Proc: TGetChildProc;
  Root: TComponent);
var
  I: Integer;
  C: TControl;
  DesignerRootItem: TCubxItem;
begin
  { Needed to fake the DFM streaming system: the owner of the items is the
    form, not the toolbar nor Self, but the parent must be the toolbar.
    GetChildren passes the children components of Self to the DFM streaming
    system; the same is done for the controls of the TCubxControlItems. }
  DesignerRootItem := GetItems;
  TCubxItemAccess(DesignerRootItem).GetChildren(Proc, Root);
  for I := 0 to DesignerRootItem.Count - 1 do
    if DesignerRootItem[I] is TCubxControlItem then begin
      C := TCubxControlItem(DesignerRootItem[I]).Control;
      if Assigned(C) then
        if CubxFindControl(Self, C) = -1 then Proc(C);
    end;
  inherited;
end;

procedure TCubxCustomDockablePanel.DoneReadingPositionData(
  const Data: TCubxReadPositionData);
begin
  inherited;

  { Special case: when it's floating and minimized, force the state }
  if Floating and (FLoadedState = wsMinimized) then begin
    FState.DockedState := FLoadedState;
    Parent.ClientHeight := FPanel.Height;
  end;

  { Update the buttons state }
  FOptions.SetupButtonIcon(FOptions.MinimizeButton);
  FOptions.SetupButtonIcon(FOptions.MaximizeButton);
end;

procedure TCubxCustomDockablePanel.ReadPositionData(
  const Data: TCubxReadPositionData);
var
  DPI, ScaleDPI: Integer;
begin
  { The ancestor class scales the DockPos, FloatLeft, FloatTop,
    ClientAreaWidth and ClientAreaHeight. }
  inherited;

  { Load FLoadedBarSize and FLoadedDockPos }
  FLoadedBarSize.cx := ClientAreaWidth;
  FLoadedBarSize.cy := ClientAreaHeight;
  FLoadedDockPos := DockPos;

  { Load FloatingClientWidth/FloatingClientHeight, RestoreSize, State }
  with Data do begin
    { The port scales from the DPI stored with the position data to the
      window's current DPI (CubxGetControlDPI replaces CurrentPPI). }
    ScaleDPI := CubxGetControlDPI(Self);
    { Read the saved DPI and scale }
    DPI := ReadIntProc(Name, 'DPI', 96, ExtraData);
    FFloatingClientWidth := MulDiv(ReadIntProc(Name, rvFloatingClientWidth,
      0, ExtraData), ScaleDPI, DPI);
    FFloatingClientHeight := MulDiv(ReadIntProc(Name, rvFloatingClientHeight,
      0, ExtraData), ScaleDPI, DPI);
    FState.RestoreSize := MulDiv(ReadIntProc(Name, rvRestoreSize, 0,
      ExtraData), ScaleDPI, DPI);
    FState.DockedState := TWindowState(ReadIntProc(Name, rvState, 0,
      ExtraData));
    FLoadedState := FState.DockedState;
    if FState.DockedState = wsMinimized then
      FState.MinimizedHeight := Height;
  end;
end;

procedure TCubxCustomDockablePanel.WritePositionData(
  const Data: TCubxWritePositionData);
begin
  inherited;

  { Save FloatingClientWidth/FloatingClientHeight, RestoreSize, State }
  with Data do begin
    WriteIntProc(Name, rvFloatingClientWidth, FFloatingClientWidth,
      ExtraData);
    WriteIntProc(Name, rvFloatingClientHeight, FFloatingClientHeight,
      ExtraData);
    WriteIntProc(Name, rvRestoreSize, FState.RestoreSize, ExtraData);
    WriteIntProc(Name, rvState, Integer(FState.DockedState), ExtraData);
  end;
end;

function TCubxCustomDockablePanel.IsResizable: Boolean;
var
  MinW, MinH, MaxW, MaxH: TConstraintSize;
begin
  Result := False;
  if FState.DockedState <> wsMinimized then begin
    { ConstrainedResize needs exact TConstraintSize var args — the
      legacy design packed them into a TRect. }
    MinW := 1;
    MinH := 1;
    MaxW := 0;
    MaxH := 0;
    ConstrainedResize(MinW, MinH, MaxW, MaxH);
    Result := (MinH <> MaxH) and (MinW <> MaxW);
  end;
end;

function TCubxCustomDockablePanel.IsVerticalTitleBar: Boolean;
begin
  Result := FPanel.Align in [alLeft, alRight];
end;

function TCubxCustomDockablePanel.Maximize: Boolean;
begin
  Result := False;
  if not Maximized then begin
    { Do not maximize if it's the only DP on the dock }
    if Docked and (CurrentDock.ToolbarCount > 1) then begin
      FIsManualSizing := True;
      try
        Result := InternalMaximize(False);
      finally
        FIsManualSizing := False;
      end;
    end;
  end;

  if Result then
    DoWindowStateChanged(wsMaximized);
end;

function TCubxCustomDockablePanel.Maximized: Boolean;
begin
  if Floating then
    Result := False
  else
    Result := FState.DockedState = wsMaximized;
end;

function TCubxCustomDockablePanel.Minimize: Boolean;
var
  CanMinimize: Boolean;
  I, MinimizedCount: Integer;
  L: TList;
  MultiDock: TCubxCustomMultiDock;
begin
  Result := False;
  if Floating then begin
    if FState.DockedState <> wsMinimized then begin
      FState.DockedState := wsMinimized;
      FState.RestoreSize := Parent.Height;
      Parent.ClientHeight := MinClientHeight;
      FState.MinimizedHeight := Height;
      FOptions.SetupButtonIcon(FOptions.MinimizeButton);
      FOptions.SetupButtonIcon(FOptions.MaximizeButton);
      Result := True;
    end;
  end
  else
    if Docked and (FState.DockedState <> wsMinimized) then begin
      MultiDock := TCubxCustomMultiDock(CurrentDock);
      L := TList.Create;
      try
        MultiDock.GetDockablePanelList(L);
        { Only minimize if it's horizontal and it's the only DP on the
          dock, or if it's vertical and it's not the only DP on the dock
          and the rest of the siblings are not minimized }
        MinimizedCount := 0;
        if not MultiDock.IsVertical then
          CanMinimize := L.Count = 1
        else begin
          for I := 0 to L.Count - 1 do
            if TCubxCustomDockablePanel(L[I]).FState.DockedState =
              wsMinimized then
              Inc(MinimizedCount);
          CanMinimize := (L.Count > 1) and (L.Count - 1 > MinimizedCount);
        end;

        if CanMinimize then begin
          FIsManualSizing := True;
          try
            if Height > MinClientHeight then
              FState.RestoreSize := Height;
            if CubxResizePanel(Self, MinClientHeight,
              dprtMinimizeOrRestore) then begin
              FState.DockedState := wsMinimized;
              FState.MinimizedHeight := Height;
              FOptions.SetupButtonIcon(FOptions.MinimizeButton);
              FOptions.SetupButtonIcon(FOptions.MaximizeButton);
              Result := True;
            end;
          finally
            FIsManualSizing := False;
          end;
        end;

      finally
        L.Free;
      end;
    end;

  if Result then
    DoWindowStateChanged(wsMinimized);
end;

function TCubxCustomDockablePanel.Minimized: Boolean;
begin
  Result := FState.DockedState = wsMinimized;
end;

function TCubxCustomDockablePanel.Restore: Boolean;
var
  I: Integer;
  DkPanel: TCubxCustomDockablePanel;
begin
  Result := False;
  FIsManualSizing := True;
  try
    if Floating then begin
      if FState.DockedState = wsMinimized then begin
        FState.DockedState := wsNormal;
        Parent.Height := FState.RestoreSize;
        Result := True;
      end;
    end
    else
      if Docked then begin
        case FState.DockedState of
          wsNormal: ;
          wsMinimized:
            begin
              Result := CubxResizePanel(Self, FState.RestoreSize,
                dprtMinimizeOrRestore);
              if Result then begin
                FState.DockedState := wsNormal;

                { If a sibling was maximized, restore it }
                if Assigned(CurrentDock) then begin
                  for I := 0 to CurrentDock.ToolbarCount - 1 do
                    if CurrentDock.Toolbars[I] <>
                      TCubxCustomDockableWindow(Self) then begin
                      DkPanel := TCubxCustomDockablePanel(
                        CurrentDock.Toolbars[I]);
                      if DkPanel.Maximized then begin
                        DkPanel.FState.DockedState := wsNormal;
                        DkPanel.Options.SetupButtonIcon(
                          DkPanel.Options.MaximizeButton);
                        Break;
                      end;
                    end;
                end;
              end;
            end;
          wsMaximized:
            begin
              Result := InternalMaximize(True);
            end;
        end;
      end;

    FOptions.SetupButtonIcon(FOptions.MinimizeButton);
    FOptions.SetupButtonIcon(FOptions.MaximizeButton);
  finally
    FIsManualSizing := False;
  end;

  if Result then
    DoWindowStateChanged(wsNormal);
end;

function TCubxCustomDockablePanel.SizeToggle(ToMaximize: Boolean): Boolean;
begin
  if (Minimized and not ToMaximize) or (Maximized and ToMaximize) then
    Result := Restore
  else
    if ToMaximize then Result := Maximize
    else Result := Minimize;
end;

constructor TCubxCustomSplitter.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];

  Width := 5;
  Height := 100;
  Align := alLeft;
  Cursor := crSizeWE;
  Color := clNone;
  FResizeStyle := rsUpdate;
  FOldSize := -1;
  FMinSize := 0;
  FGripSize := 50;
  FGripHotTrack := True;
  FAutoCalcMaxSize := True;
  FRestorePos := 60;

  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxCustomSplitter.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  FreeAndNil(FMouseBrush);
  inherited Destroy;
end;

procedure TCubxCustomSplitter.ChangeScale(M, D: Integer);
begin
  inherited;
  { NOTE: the legacy design signature takes a third isDpiChange parameter;
    the port keeps the 2-arg form (locked decision). }
  FGripSize := MulDiv(FGripSize, M, D);
  FRestorePos := MulDiv(FRestorePos, M, D);
end;

procedure TCubxCustomSplitter.DoDrawBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then
    FOnDrawBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxCustomSplitter.DoMoved;
begin
  if Assigned(FOnMoved) then
    FOnMoved(Self);
end;

function TCubxCustomSplitter.DoMoving(var NewSize: Integer): Boolean;
begin
  Result := True;
  if Assigned(FOnMoving) then
    FOnMoving(Self, NewSize, Result);
  if Result and (NewSize < FMinSize) then
    NewSize := 0;
end;

function TCubxCustomSplitter.IsVertical: Boolean;
begin
  Result := not (Align in [alTop, alBottom]);
end;

procedure TCubxCustomSplitter.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  C: TControl;
  F: TCustomForm;
  P: TPoint;
  I: Integer;
begin
  inherited;

  if (Button = mbLeft) and not (ssDouble in Shift) then begin
    C := ValidateSplitControl;
    if C = nil then Exit;

    P := Point(X, Y);
    if (FGripSize > 0) and PtInRect(GripRect, P) then
      FMouseDownOnGrip := True;

    FMouseSplitControl := C;
    FMouseDownPos := P;

    if AutoCalcMaxSize and Assigned(FMouseSplitControl) then begin
      if Align in [alLeft, alRight] then begin
        FMaxSize := Parent.ClientWidth - FMinSize - Width;
        for I := 0 to Parent.ControlCount - 1 do
          with Parent.Controls[I] do
            if Visible and (Align in [alLeft, alRight]) then
              Dec(FMaxSize, Width);
        Inc(FMaxSize, FMouseSplitControl.Width);
      end
      else begin
        FMaxSize := Parent.ClientHeight - FMinSize - Height;
        for I := 0 to Parent.ControlCount - 1 do
          with Parent.Controls[I] do
            if Visible and (Align in [alTop, alBottom]) then
              Dec(FMaxSize, Height);
        Inc(FMaxSize, FMouseSplitControl.Height);
      end;
    end;

    MouseCalcSplitSize(X, Y, FNewSize, FSplitLinePaintingPos);
    MouseAllocateLineDC;
    FMousePrevSplitControlSize := FNewSize;

    { When the ESC key is pressed we must abort the moving with
      StopSizing; for that we must intercept the key event from the
      Active control.
      NOTE: the legacy design uses a ValidParentForm helper from its dock
      library (not part of the vendored sources); the port uses the LCL
      GetParentForm. }
    F := GetParentForm(Self);
    if Assigned(F) then
      if F.ActiveControl <> nil then begin
        FMouseActiveControl := F.ActiveControl;
        FOldKeyDown := TCubxWinControlAccess(FMouseActiveControl).OnKeyDown;
        TCubxWinControlAccess(FMouseActiveControl).OnKeyDown :=
          @MouseFocusKeyDown;
      end;

    if ResizeStyle in [rsLine, rsPattern] then MouseDrawLine;
  end;
end;

procedure TCubxCustomSplitter.MouseMove(Shift: TShiftState;
  X, Y: Integer);
var
  I, Split: Integer;
  GripR: TRect;
  MouseInGrip: Boolean;
begin
  inherited;

  if (ssLeft in Shift) and not (ssDouble in Shift) and
    Assigned(FMouseSplitControl) then begin
    MouseCalcSplitSize(X, Y, I, Split);
    if DoMoving(I) then begin
      FMoving := True;
      if ResizeStyle in [rsLine, rsPattern] then MouseDrawLine;
      FNewSize := I;
      FSplitLinePaintingPos := Split;
      case ResizeStyle of
        rsUpdate: UpdateControlSize(FMouseSplitControl);
        rsLine, rsPattern: MouseDrawLine;
      end;
    end;
  end;

  { Track the mouse to invalidate the Grip when the mouse enters or
    leaves the grip zone }
  if (FGripSize > 0) and not FMoving then begin
    GripR := GripRect;
    MouseInGrip := PtInRect(GripR, Point(X, Y));
    if (MouseInGrip <> FMouseOverGrip) then begin
      FMouseOverGrip := MouseInGrip;
      InvalidateGrip;
    end;
  end;
end;

procedure TCubxCustomSplitter.MouseUp(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  P: TPoint;
begin
  inherited;

  if (Button = mbLeft) and not (ssDouble in Shift) and
    Assigned(FMouseSplitControl) then begin
    P := Point(X, Y);
    if ResizeStyle in [rsLine, rsPattern] then MouseDrawLine;
    UpdateControlSize(FMouseSplitControl);
    { If the splitter was minimized then RestorePos should be the
      MouseDown point }
    if not FMouseDownOnGrip and FMoving and (FNewSize = 0) and
      (FMousePrevSplitControlSize <> 0) then
      FRestorePos := FMousePrevSplitControlSize;

    if (FGripSize > 0) and FMouseDownOnGrip then begin
      if not FMoving and PtInRect(GripRect, P) then
        Toggle;
      FMouseDownOnGrip := False;
      FMouseOverGrip := False;
      InvalidateGrip;
    end;

    MouseStopSizing;
  end;
end;

procedure TCubxCustomSplitter.Paint;
var
  ClientR, R, DragHandleR: TRect;
  C1, C2: TColor;
  PaintDefault: Boolean;
  SkinType: TCubxSkinType;
begin
  ClientR := ClientRect;
  SkinType := CubxSkinManager.GetSkinType(Self);
  PaintDefault := True;
  DoDrawBackground(Canvas, ClientR, pstPrePaint, PaintDefault);
  if PaintDefault then begin
    { Paint background.
      NOTE: the legacy design resolved the default clBtnFace through the
      control's style services; the non-skin path uses it directly. }
    if SkinType = sknSkin then
      CubxSkinManager.CurrentSkin.PaintBackground(Canvas, ClientR,
        skncSplitter, sknsNormal, True, False, IsVertical)
    else begin
      if Color = clNone then
        Canvas.Brush.Color := clBtnFace
      else
        Canvas.Brush.Color := Color;
      CubxFillRect(Canvas, ClientR, Canvas.Brush.Color);
    end;

    { Paint grip.
      NOTE: the legacy design's PPIScale maps to CubxScaleDPIForWindow
      (TCubxCustomToolbar.PPIScale precedent). }
    R := GripRect;
    DragHandleR := R;
    if IsVertical then
      InflateRect(DragHandleR, 0, -CubxScaleDPIForWindow(10, Handle))
    else
      InflateRect(DragHandleR, -CubxScaleDPIForWindow(10, Handle), 0);

    if SkinType = sknSkin then begin
      if FMouseOverGrip then
        CubxSkinManager.CurrentSkin.PaintBackground(Canvas, R,
          skncButton, sknsNormal, True, True, False,
          [akLeft, akTop, akRight, akBottom]);
      C1 := CubxSkinManager.CurrentSkin.Options(skncToolbarGrip).Body.Color1;
      C2 := CubxSkinManager.CurrentSkin.Options(skncToolbarGrip).Body.Color2;
    end
    else begin
      { NOTE: the legacy design resolves the grip colors through the control's
        style services; the port reads the system colors under the themed
        skin and keeps the plain constants otherwise. }
      if SkinType = sknWindows then begin
        C1 := GetSysColor(COLOR_BTNSHADOW);
        C2 := GetSysColor(COLOR_WINDOW);
      end
      else begin
        C1 := clBtnShadow;
        C2 := clWindow;
      end;
    end;
    CubxDrawXPGrip(Canvas, DragHandleR, C1, C2, CubxGetControlDPI(Self));
  end;

  PaintDefault := True;
  DoDrawBackground(Canvas, ClientR, pstPostPaint, PaintDefault);
end;

procedure TCubxCustomSplitter.RequestAlign;
begin
  inherited;
  if Align in [alTop, alBottom] then
    Cursor := crSizeNS
  else
    Cursor := crSizeWE;
end;

procedure TCubxCustomSplitter.ChangeSplitControlSize(NewControlSize: Integer);
var
  C: TControl;
begin
  if not (csDesigning in ComponentState) then begin
    C := ValidateSplitControl;
    if C = nil then Exit;

    if NewControlSize < FMinSize then
      NewControlSize := FMinSize;
    if DoMoving(NewControlSize) then begin
      { If minimizing save restore position }
      if NewControlSize = FMinSize then begin
        if IsVertical then
          FRestorePos := C.Width
        else
          FRestorePos := C.Height;
      end;

      FMoving := True;
      FNewSize := NewControlSize;
      UpdateControlSize(C);
    end;
    FMoving := False;
  end;
end;

procedure TCubxCustomSplitter.InvalidateGrip;
begin
  if FGripHotTrack then
    Invalidate;
end;

procedure TCubxCustomSplitter.Minimize;
begin
  ChangeSplitControlSize(0);
end;

procedure TCubxCustomSplitter.Restore;
begin
  if Minimized then
    ChangeSplitControlSize(FRestorePos);
end;

procedure TCubxCustomSplitter.Toggle;
begin
  if Minimized then
    Restore
  else
    Minimize;
end;

function TCubxCustomSplitter.GetGripRect: TRect;
begin
  Result := Rect(0, 0, 0, 0);
  if FGripSize > 0 then
    if IsVertical then
      Result := Bounds(0, (Height - FGripSize) div 2, Width, FGripSize)
    else
      Result := Bounds((Width - FGripSize) div 2, 0, FGripSize, Height);
end;

function TCubxCustomSplitter.GetMinimized: Boolean;
var
  I, MinW, MinH: Integer;
  C: TControl;
begin
  Result := False;
  C := ValidateSplitControl;
  if Assigned(C) then begin
    MinW := C.Constraints.MinWidth;
    MinH := C.Constraints.MinHeight;

    if FMinSize > MinW then
      MinW := FMinSize;
    if FMinSize > MinH then
      MinH := FMinSize;

    if IsVertical then begin
      I := C.Width;
      Result := I <= MinW;
    end
    else begin
      I := C.Height;
      Result := I <= MinH;
    end;
  end;
end;

procedure TCubxCustomSplitter.SetGripSize(const Value: Integer);
begin
  if FGripSize <> Value then begin
    if Value < 0 then
      FGripSize := 0
    else
      FGripSize := Value;
    InvalidateGrip;
  end;
end;

procedure TCubxCustomSplitter.SetMinSize(const Value: Integer);
begin
  if (Value <> FMinSize) and (Value >= 0) then
    FMinSize := Value;
end;

procedure TCubxCustomSplitter.UpdateControlSize(SplitControl: TControl);
begin
  if (FOldSize <> FNewSize) and Assigned(SplitControl) then begin
    case Align of
      alLeft:
        begin
          CubxResizeAlignedControl(SplitControl, FNewSize, Self);
          FOldSize := SplitControl.Width;
        end;
      alTop:
        begin
          CubxResizeAlignedControl(SplitControl, FNewSize, Self);
          FOldSize := SplitControl.Height;
        end;
      alRight:
        begin
          CubxResizeAlignedControl(SplitControl, FNewSize, Self);
          FOldSize := SplitControl.Width;
        end;
      alBottom:
        begin
          CubxResizeAlignedControl(SplitControl, FNewSize, Self);
          FOldSize := SplitControl.Height;
        end;
    end;
    Update;
    DoMoved;
  end;
end;

procedure TCubxCustomSplitter.MouseCalcSplitSize(X, Y: Integer;
  var NewSize, Split: Integer);
var
  I: Integer;
begin
  if Assigned(FMouseSplitControl) then begin
    if IsVertical then
      Split := X - FMouseDownPos.X
    else
      Split := Y - FMouseDownPos.Y;

    I := 0;
    case Align of
      alLeft: I := FMouseSplitControl.Width + Split;
      alRight: I := FMouseSplitControl.Width - Split;
      alTop: I := FMouseSplitControl.Height + Split;
      alBottom: I := FMouseSplitControl.Height - Split;
    end;

    NewSize := I;
    if I < FMinSize then
      NewSize := FMinSize
    else
      if AutoCalcMaxSize and (I > FMaxSize) then
        NewSize := FMaxSize;  { Use the Maximum Size }

    if I <> NewSize then begin
      if Align in [alRight, alBottom] then
        I := I - NewSize
      else
        I := NewSize - I;
      Inc(Split, I);
    end;
  end;
end;

procedure TCubxCustomSplitter.MouseAllocateLineDC;
begin
  FMouseLineDC := GetDCEx(Parent.Handle, 0,
    DCX_CACHE or DCX_CLIPSIBLINGS or DCX_LOCKWINDOWUPDATE);
  if ResizeStyle = rsPattern then begin
    if FMouseBrush = nil then begin
      FMouseBrush := TBrush.Create;
      { NOTE: the legacy design allocates a fresh 2x2 black/white
        checkerboard (AllocPatternBitmap); the port reuses the cached
        dither bitmap (CubxItem precedent). TBrush does not own the
        bitmap, so sharing it is safe. }
      FMouseBrush.Bitmap := CubxGetDitherBitmap;
    end;
    { NOTE: TBrush.Handle is deprecated in LCL; Legacy design.Handle is the
      supported accessor and allocates the brush handle on demand. }
    FMousePrevBrush := SelectObject(FMouseLineDC,
      FMouseBrush.Reference.Handle);
  end;
end;

procedure TCubxCustomSplitter.MouseReleaseLineDC;
begin
  if FMousePrevBrush <> 0 then
    SelectObject(FMouseLineDC, FMousePrevBrush);
  ReleaseDC(Parent.Handle, FMouseLineDC);
  if FMouseBrush <> nil then
    FreeAndNil(FMouseBrush);
end;

procedure TCubxCustomSplitter.MouseDrawLine;
var
  P: TPoint;
begin
  FMouseLineVisible := not FMouseLineVisible;
  P := Point(Left, Top);
  if IsVertical then
    P.X := Left + FSplitLinePaintingPos
  else
    P.Y := Top + FSplitLinePaintingPos;
  PatBlt(FMouseLineDC, P.X, P.Y, Width, Height, PATINVERT);
end;

procedure TCubxCustomSplitter.MouseFocusKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
    MouseStopSizing
  else if Assigned(FOldKeyDown) then
    FOldKeyDown(Sender, Key, Shift);
end;

function TCubxCustomSplitter.ValidateSplitControl: TControl;
{ Find the control that the Splitter must resize }
var
  P: TPoint;
  I: Integer;
  R: TRect;
  C, ZeroSized: TControl;
begin
  Result := nil;
  ZeroSized := nil;

  P := Point(Left, Top);
  { NOTE: the legacy design applies the QC#68209 margin fixes here
    (AlignWithMargins/Margins); LCL's TControl has no margins support,
    so the probe point and the zero-sized checks use the raw bounds. }
  case Align of
    alLeft: Dec(P.X);
    alRight: Inc(P.X, Width);
    alTop: Dec(P.Y);
    alBottom: Inc(P.Y, Height);
  else
    Exit;
  end;

  { Try to find the Split Control }
  for I := 0 to Parent.ControlCount - 1 do begin
    C := Parent.Controls[I];
    { Can't be a StatusBar, a Splitter or a regular Toolbar Dock.
      NOTE: the legacy design excludes its own skin status bar class too;
      dropped — no status bar ported yet. }
    if C.Visible and (C.Align = Align) and
      not (C is TStatusBar) and
      not ((C is TCubxCustomSplitter) or (C is TSplitter)) and
      not ((C is TCubxDock) and not (C is TCubxCustomMultiDock)) then
    begin
      R := C.BoundsRect;

      case Align of
        alLeft, alRight:
          if (R.Right - R.Left) = 0 then
            if (R.Left = Left) or (R.Left = Left + Width) then
              ZeroSized := C;
        alTop, alBottom:
          if (R.Bottom - R.Top) = 0 then
            if (R.Top = Top) or (R.Top = Top + Height) then
              ZeroSized := C;
      end;

      if (Result = nil) and PtInRect(R, P) then
        Result := C;
    end;
  end;

  { Zero sized control has the priority }
  if Assigned(ZeroSized) then
    Result := ZeroSized;

  { Don't try to resize an empty MultiDock }
  if Assigned(Result) and (Result is TCubxCustomMultiDock) then
    if TCubxCustomMultiDock(Result).ToolbarCount = 0 then begin
      Result := nil;
      Exit;
    end;
end;

procedure TCubxCustomSplitter.CMMouseleave(var Message: TLMessage);
begin
  inherited;
  if FMouseOverGrip and not FMoving then begin
    FMouseOverGrip := False;
    InvalidateGrip;
  end;
end;

procedure TCubxCustomSplitter.WMSkinChange(var Message: TLMessage);
begin
  Invalidate;
end;

procedure TCubxCustomSplitter.WMEraseBkgnd(var Message: TLMEraseBkgnd);
begin
  { The splitter paints its whole client area in Paint (csOpaque), so
    the default erase is suppressed. }
  Message.Result := 1;
end;

procedure TCubxCustomSplitter.MouseStopSizing;
begin
  { NOTE: LCL has no base MouseStopSizing; the legacy design does not call
    inherited either (FPC would treat it as a no-op anyway). }
  if Assigned(FMouseSplitControl) then begin
    if FMouseLineVisible then MouseDrawLine;
    FMouseSplitControl := nil;
    MouseReleaseLineDC;
    if Assigned(FMouseActiveControl) then begin
      TCubxWinControlAccess(FMouseActiveControl).OnKeyDown := FOldKeyDown;
      FMouseActiveControl := nil;
    end;
  end;
  DoMoved;
  FMoving := False;
end;

{ ---------------------------------------------------------------------------
  INI persistence (pass 2)

  The legacy design wraps the base dock-engine positions routines with
  Before/After hooks that store the panel-specific state: the MultiDock
  widths/heights and the Splitter restore positions. FPC gives unit-level
  procedures unit-wide visibility over the classes of the same unit, so
  the hooks touch the fields directly, like the legacy design does.

  NOTE: the legacy design checks the published mirror class for the MultiDock
  hooks but the custom base class for the splitters; kept as-is.
}

procedure CubxDockPanelUpdateMultiDocksAfterLoad(
  const M: TCubxCustomMultiDock);
{ The base CubxCustomLoadPositions doesn't correctly position the DPs
  after they are loaded: it updates the DockPos and Size toolbar by
  toolbar, right after each toolbar's Parent is set. DockPos and Size
  should be changed after all the toolbars' Parent is changed. }
var
  J: Integer;
  DP: TCubxCustomDockablePanel;
  L: TList;
  Sz: TSize;
  R: TRect;
begin
  L := TList.Create;
  M.BeginUpdate;
  try
    M.GetDockablePanelList(L);
    for J := 0 to L.Count - 1 do begin
      DP := TCubxCustomDockablePanel(L[J]);
      if DP.FLoadedDockPos > -1 then
        DP.DockPos := DP.FLoadedDockPos;
      Windows.GetClientRect(DP.Handle, R);
      Sz := DP.FLoadedBarSize;
      if M.IsVertical then begin
        if Sz.cy > 0 then
          DP.Height := DP.Height - R.Bottom + Sz.cy;
      end
      else begin
        if Sz.cx > 0 then
          DP.Width := DP.Width - R.Right + Sz.cx;
      end;
    end;
  finally
    M.EndUpdate;
    L.Free;
  end;
end;

procedure CubxDockPanelUpdateBeforeLoadIni(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String;
  LockedDocks: TList);
var
  I: Integer;
  Dock: TCubxDock;
  MultiDock: TCubxMultiDock;
begin
  for I := 0 to OwnerComponent.ComponentCount - 1 do begin
    if OwnerComponent.Components[I] is TCubxMultiDock then begin
      MultiDock := TCubxMultiDock(OwnerComponent.Components[I]);
      { Set the flag to allow resizing of FixedDockedSize DPs }
      MultiDock.FReadingPositionData := True;
    end;
    { Set AllowDrag to true on all the Docks, otherwise the base
      CubxCustomLoadPositions won't load the locked toolbars }
    if OwnerComponent.Components[I] is TCubxDock then begin
      Dock := TCubxDock(OwnerComponent.Components[I]);
      if not Dock.AllowDrag then begin
        Dock.AllowDrag := True;
        LockedDocks.Add(Dock);
      end;
    end;
  end;
end;

procedure CubxDockPanelUpdateAfterLoadIni(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String;
  LockedDocks: TList);
var
  I, W, H: Integer;
  Dock: TCubxDock;
  MultiDock: TCubxMultiDock;
  Splitter: TCubxCustomSplitter;
begin
  for I := 0 to OwnerComponent.ComponentCount - 1 do begin
    { Load the MultiDock size }
    if OwnerComponent.Components[I] is TCubxMultiDock then begin
      MultiDock := TCubxMultiDock(OwnerComponent.Components[I]);
      { Reset the flag }
      MultiDock.FReadingPositionData := False;
      if MultiDock.ToolbarCount > 0 then begin
        W := IniFile.ReadInteger(SectionNamePrefix + MultiDock.Name,
          rvMultiDockWidth, -1);
        H := IniFile.ReadInteger(SectionNamePrefix + MultiDock.Name,
          rvMultiDockHeight, -1);
        Splitter := MultiDock.GetAdjacentSplitter;
        if Assigned(Splitter) then begin
          case MultiDock.Align of
            alLeft, alRight:
              if (W > -1) and (W <> MultiDock.Width) then
                CubxResizeAlignedControl(MultiDock, W, Splitter);
            alTop, alBottom:
              if (H > -1) and (H <> MultiDock.Height) then
                CubxResizeAlignedControl(MultiDock, H, Splitter);
          end;
          { Re-align the adjacent splitter }
          MultiDock.InsertingOnEmptyDock(Splitter);
        end;

        { Update the size and position of the DPs }
        CubxDockPanelUpdateMultiDocksAfterLoad(MultiDock);
      end;
    end;

    { Load Splitter.RestorePos }
    if OwnerComponent.Components[I] is TCubxCustomSplitter then begin
      Splitter := TCubxCustomSplitter(OwnerComponent.Components[I]);
      Splitter.FRestorePos := IniFile.ReadInteger(
        SectionNamePrefix + Splitter.Name, rvSplitterRestorePos, 60);
    end;
  end;

  { Restore AllowDrag on the LockedDocks }
  for I := 0 to LockedDocks.Count - 1 do begin
    Dock := TCubxDock(LockedDocks[I]);
    Dock.AllowDrag := False;
  end;
end;

procedure CubxDockPanelUpdateBeforeSaveIni(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String;
  LockedDocks: TList);
var
  I: Integer;
  Dock: TCubxDock;
begin
  for I := 0 to OwnerComponent.ComponentCount - 1 do begin
    { Set AllowDrag to true on all the Docks, otherwise the base
      CubxCustomSavePositions won't save the locked toolbars }
    if OwnerComponent.Components[I] is TCubxDock then begin
      Dock := TCubxDock(OwnerComponent.Components[I]);
      if not Dock.AllowDrag then begin
        Dock.AllowDrag := True;
        LockedDocks.Add(Dock);
      end;
    end;
  end;
end;

procedure CubxDockPanelUpdateAfterSaveIni(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String;
  LockedDocks: TList);
var
  I: Integer;
  Dock: TCubxDock;
  MultiDock: TCubxMultiDock;
  Splitter: TCubxCustomSplitter;
begin
  for I := 0 to OwnerComponent.ComponentCount - 1 do begin
    { Save the MultiDock size }
    if OwnerComponent.Components[I] is TCubxMultiDock then begin
      MultiDock := TCubxMultiDock(OwnerComponent.Components[I]);
      if MultiDock.ToolbarCount > 0 then begin
        IniFile.WriteInteger(SectionNamePrefix + MultiDock.Name,
          rvMultiDockWidth, MultiDock.Width);
        IniFile.WriteInteger(SectionNamePrefix + MultiDock.Name,
          rvMultiDockHeight, MultiDock.Height);
      end;
    end;

    { Save the Splitter.RestorePos }
    if OwnerComponent.Components[I] is TCubxCustomSplitter then begin
      Splitter := TCubxCustomSplitter(OwnerComponent.Components[I]);
      IniFile.WriteInteger(SectionNamePrefix + Splitter.Name,
        rvSplitterRestorePos, Splitter.FRestorePos);
    end;
  end;

  { Restore AllowDrag on the LockedDocks }
  for I := 0 to LockedDocks.Count - 1 do begin
    Dock := TCubxDock(LockedDocks[I]);
    Dock.AllowDrag := False;
  end;
end;

procedure CubxDockPanelIniLoadPositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String);
var
  LockedDocks: TList;
begin
  LockedDocks := TList.Create;
  try
    CubxDockPanelUpdateBeforeLoadIni(OwnerComponent, IniFile,
      SectionNamePrefix, LockedDocks);
    CubxIniLoadPositions(OwnerComponent, IniFile, SectionNamePrefix);
    CubxDockPanelUpdateAfterLoadIni(OwnerComponent, IniFile,
      SectionNamePrefix, LockedDocks);
  finally
    LockedDocks.Free;
  end;
end;

procedure CubxDockPanelIniSavePositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String);
var
  LockedDocks: TList;
begin
  LockedDocks := TList.Create;
  try
    CubxDockPanelUpdateBeforeSaveIni(OwnerComponent, IniFile,
      SectionNamePrefix, LockedDocks);
    CubxIniSavePositions(OwnerComponent, IniFile, SectionNamePrefix);
    CubxDockPanelUpdateAfterSaveIni(OwnerComponent, IniFile,
      SectionNamePrefix, LockedDocks);
  finally
    LockedDocks.Free;
  end;
end;

procedure CubxDockPanelIniLoadPositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String);
var
  MemIniFile: TMemIniFile;
begin
  { Use TMemIniFile instead of TIniFile for better readability and to work
    around the QC #7363 bug report (legacy design NOTE kept). }
  MemIniFile := TMemIniFile.Create(Filename);
  try
    CubxDockPanelIniLoadPositions(OwnerComponent, MemIniFile,
      SectionNamePrefix);
  finally
    MemIniFile.Free;
  end;
end;

procedure CubxDockPanelIniSavePositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String);
var
  MemIniFile: TMemIniFile;
begin
  { Use TMemIniFile instead of TIniFile for better readability and to work
    around the QC #7363 bug report (legacy design NOTE kept). }
  MemIniFile := TMemIniFile.Create(Filename);
  try
    CubxDockPanelIniSavePositions(OwnerComponent, MemIniFile,
      SectionNamePrefix);
    MemIniFile.UpdateFile;
  finally
    MemIniFile.Free;
  end;
end;

end.
