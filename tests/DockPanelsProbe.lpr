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

{ DockPanelsProbe - runtime validation of the dockable-panel system
  (CubxDockPanels.pas): MultiDock container basics, panel docking,
  minimize/maximize/restore, the splitter drag/minimize/toggle paths,
  the panel NC hit-test split-resize edges, a floating round-trip and
  the CubxDockPanelIni* position persistence round-trip.

  Same pattern as DockNCProbe: a real form is shown briefly, the checks
  run synchronously (no modal drag loops are entered - the splitter
  mouse handlers are state-based, the dock drag loops are not touched)
  and PASS/FAIL lines are logged to stdout and DockPanelsProbe.log next
  to the exe. Exit code: 0 = all checks passed, 1 = failures/exception.

  It terminates by itself. }

program DockPanelsProbe;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Classes, Controls, SysUtils, IniFiles, Windows,
  LCLType, CubxDpi, CubxCommon, CubxDock, CubxToolWindow, CubxDockPanels;

const
  { Panel split-resize hit codes (must match CubxDockPanels' implementation) }
  HT_DP_SPLITRESIZELEFT = 86;
  HT_DP_SPLITRESIZERIGHT = 87;
  HT_DP_SPLITRESIZETOP = 88;
  HT_DP_SPLITRESIZEBOTTOM = 89;

var
  Log: TStringList;
  FailCount: Integer = 0;

procedure LogLine(const S: String);
begin
  Log.Add(S);
  Writeln(S);
  { Save incrementally so a crash/hang still leaves the progress on disk }
  Log.SaveToFile(IncludeTrailingPathDelimiter(
    ExtractFilePath(ParamStr(0))) + 'DockPanelsProbe.log');
end;

procedure Check(const Name: String; OK: Boolean;
  const Details: String = '');
begin
  if OK then
    LogLine('PASS: ' + Name)
  else
  begin
    Inc(FailCount);
    if Details <> '' then
      LogLine('FAIL: ' + Name + ' [' + Details + ']')
    else
      LogLine('FAIL: ' + Name);
  end;
end;

type
  { Minimal dockable window (same as DockNCProbe's): used only as a
    non-panel victim for the MultiDock request-dock rejection test - it
    is never docked. Note: 'override' is REQUIRED - without it FPC
    treats the redeclaration as hiding and the abstract base method
    stays live (EAbstractError at runtime). }
  TCubxProbeBar = class(TCubxCustomDockableWindow)
  protected
    function DoArrange(CanMoveControls: Boolean;
      PreviousDockType: TCubxDockType; NewFloating: Boolean;
      NewDock: TCubxDock): TPoint; override;
    procedure GetBaseSize(var ASize: TPoint); override;
  end;

  { Splitter subclass: re-exposes the protected mouse handlers for
    synchronous drag simulation (FPC has no cross-unit protected
    access - rule 34) and reads the protected restore position for the
    INI checks. }
  TCubxProbeSplitter = class(TCubxCustomSplitter)
  public
    procedure ProbeMouseDown(X, Y: Integer);
    procedure ProbeMouseMove(X, Y: Integer);
    procedure ProbeHoverMove(X, Y: Integer);
    procedure ProbeMouseUp(X, Y: Integer);
    property ProbeRestorePos: Integer read FRestorePos;
  end;

  { MultiDock subclass: re-exposes the protected request-dock handler
    (the engine only fires OnRequestDock from its modal drag loop). }
  TCubxProbeMultiDock = class(TCubxMultiDock)
  public
    function ProbeAcceptsDock(Bar: TCubxCustomDockableWindow): Boolean;
  end;

  { Listens for the panel state changes and the splitter move events
    (events are of-object, so the handler must live on a component). }
  TCubxProbeListener = class(TComponent)
  public
    LastWindowState: TWindowState;
    MovedCount: Integer;
    ClampTo: Integer;   { OnMoving clamps NewSize down to this value }
    procedure OnPanelStateChanged(Sender: TObject;
      AWindowState: TWindowState);
    procedure OnSplitterMoved(Sender: TObject);
    procedure OnSplitterMoving(Sender: TObject; var NewSize: Integer;
      var Accept: Boolean);
  end;

var
  Listener: TCubxProbeListener;

{ TCubxProbeBar }

function TCubxProbeBar.DoArrange(CanMoveControls: Boolean;
  PreviousDockType: TCubxDockType; NewFloating: Boolean;
  NewDock: TCubxDock): TPoint;
begin
  { Trivial: the bar wants its current size; callers add the NC area. }
  Result.X := Width;
  Result.Y := Height;
end;

procedure TCubxProbeBar.GetBaseSize(var ASize: TPoint);
begin
  ASize.X := 120;
  ASize.Y := 24;
end;

{ TCubxProbeSplitter }

procedure TCubxProbeSplitter.ProbeMouseDown(X, Y: Integer);
begin
  MouseDown(mbLeft, [], X, Y);
end;

procedure TCubxProbeSplitter.ProbeMouseMove(X, Y: Integer);
begin
  MouseMove([ssLeft], X, Y);
end;

procedure TCubxProbeSplitter.ProbeHoverMove(X, Y: Integer);
begin
  { No button held: exercises only the grip hot-track branch. }
  MouseMove([], X, Y);
end;

procedure TCubxProbeSplitter.ProbeMouseUp(X, Y: Integer);
begin
  MouseUp(mbLeft, [], X, Y);
end;

{ TCubxProbeMultiDock }

function TCubxProbeMultiDock.ProbeAcceptsDock(
  Bar: TCubxCustomDockableWindow): Boolean;
var
  Accept: Boolean;
begin
  Accept := False;
  DoRequestDock(Self, Bar, Accept);
  Result := Accept;
end;

{ TCubxProbeListener }

procedure TCubxProbeListener.OnPanelStateChanged(Sender: TObject;
  AWindowState: TWindowState);
begin
  LastWindowState := AWindowState;
end;

procedure TCubxProbeListener.OnSplitterMoved(Sender: TObject);
begin
  Inc(MovedCount);
end;

procedure TCubxProbeListener.OnSplitterMoving(Sender: TObject;
  var NewSize: Integer; var Accept: Boolean);
begin
  { ClampTo = 0 means "no clamp". }
  if (ClampTo > 0) and (NewSize > ClampTo) then
    NewSize := ClampTo;
end;

procedure RunProbe;
var
  Frm: TCustomForm;
  MD: TCubxProbeMultiDock;
  MD2: TCubxMultiDock;
  Split: TCubxProbeSplitter;
  P1, P2, P3: TCubxDockablePanel;
  Bar: TCubxProbeBar;
  L: TList;
  Idx: Integer;
  W0, H1, H2, SavedDockPos1: Integer;
  WR, RC: TRect;
  R1, R2: TRect;
  Pt: TPoint;
  Hit: Integer;
  IniPath: String;
  Ini: TIniFile;
  RaiseMsg: String;
  Moved0: Integer;

  procedure Pump(N: Integer);
  var
    K: Integer;
  begin
    for K := 1 to N do
      Application.ProcessMessages;
  end;

begin
  Listener := TCubxProbeListener.Create(nil);
  try
    Frm := TCustomForm.CreateNew(nil);
    try
      Frm.Caption := 'DockPanelsProbe';
      Frm.Position := poScreenCenter;
      Frm.Width := 640;
      Frm.Height := 480;

      LogLine('--- setup ---');

      MD := TCubxProbeMultiDock.Create(Frm);
      MD.Name := 'ProbeMultiDock';
      MD.Parent := Frm;
      MD.Align := alLeft;
      MD.Width := 200;

      Split := TCubxProbeSplitter.Create(Frm);
      Split.Name := 'ProbeSplitter';
      Split.Parent := Frm;
      Split.Align := alLeft;
      { Width 5 is the constructor default; alLeft ordering follows the
        creation order, so the splitter sits right of the MultiDock. }

      MD2 := TCubxMultiDock.Create(Frm);
      MD2.Name := 'ProbeMultiDock2';
      MD2.Parent := Frm;
      MD2.Align := alRight;
      MD2.Width := 150;
      { Position must change while the dock is empty }
      MD2.Position := dpxTop;
      Check('empty MultiDock accepts a Position change',
        MD2.Position = dpxTop, 'got ord ' + IntToStr(Ord(MD2.Position)));
      MD2.Position := dpxRight;
      Check('MultiDock back to dpxRight', MD2.Position = dpxRight);

      LogLine('step: create P1');
      P1 := TCubxDockablePanel.Create(Frm);
      P1.Name := 'ProbePanel1';
      P1.Caption := 'Panel 1';
      LogLine('step: parent P1');
      P1.Parent := MD;

      LogLine('step: create P2');
      P2 := TCubxDockablePanel.Create(Frm);
      P2.Name := 'ProbePanel2';
      P2.Caption := 'Panel 2';
      LogLine('step: parent P2');
      P2.Parent := MD;

      LogLine('step: create P3');
      P3 := TCubxDockablePanel.Create(Frm);
      P3.Name := 'ProbePanel3';
      P3.Caption := 'Panel 3';
      LogLine('step: parent P3');
      P3.Parent := MD2;

      { Never docked - only used for the request-dock type check. }
      LogLine('step: create Bar');
      Bar := TCubxProbeBar.Create(Frm);
      Bar.Name := 'ProbeBar';
      Bar.Caption := 'Probe bar';
      Bar.SetBounds(0, 0, 200, 30);

      LogLine('step: Frm.Show');
      Frm.Show;
      LogLine('step: pump 1');
      Pump(3);
      LogLine('step: ArrangeToolbars');
      MD.ArrangeToolbars;
      MD2.ArrangeToolbars;
      LogLine('step: pump 2');
      Pump(3);

      LogLine('--- MultiDock basics ---');

      Check('MultiDock position dpxLeft', MD.Position = dpxLeft,
        'got ord ' + IntToStr(Ord(MD.Position)));
      Check('MultiDock IsVertical', MD.IsVertical);
      Check('panel 1 docked on MultiDock',
        P1.Docked and (P1.CurrentDock = MD),
        'docked=' + BoolToStr(P1.Docked, True));
      Check('panel 2 docked on MultiDock',
        P2.Docked and (P2.CurrentDock = MD));
      Check('panel 3 docked on MultiDock2',
        P3.Docked and (P3.CurrentDock = MD2));
      LogLine('diag: P1=' + IntToStr(P1.Width) + 'x' +
        IntToStr(P1.Height) + ' P2=' + IntToStr(P2.Width) + 'x' +
        IntToStr(P2.Height) + ' P3=' + IntToStr(P3.Width) + 'x' +
        IntToStr(P3.Height) + ' MD client=' +
        IntToStr(MD.ClientWidth) + 'x' + IntToStr(MD.ClientHeight));
      Check('panel heights positive', (P1.Height > 0) and (P2.Height > 0),
        'P1=' + IntToStr(P1.Height) + ' P2=' + IntToStr(P2.Height));
      Check('panel 2 height within the dock',
        P2.Height <= MD.ClientHeight,
        'P2=' + IntToStr(P2.Height) + ' dock=' +
        IntToStr(MD.ClientHeight));

      L := TList.Create;
      try
        MD.GetDockablePanelList(L);
        Check('panel list count = 2', L.Count = 2,
          'got ' + IntToStr(L.Count));
        MD.GetDockablePanelDockIndex(L, P1, Idx);
        Check('panel 1 dock index 0', Idx = 0, 'got ' + IntToStr(Idx));
        MD.GetDockablePanelDockIndex(L, P2, Idx);
        Check('panel 2 dock index 1', Idx = 1, 'got ' + IntToStr(Idx));
      finally
        L.Free;
      end;

      Check('LimitToOneRow defaults True', MD.LimitToOneRow);
      MD.LimitToOneRow := False;
      Check('LimitToOneRow setter ignores False', MD.LimitToOneRow);

      { SetPosition with controls must raise }
      RaiseMsg := '';
      try
        MD.Position := dpxTop;
      except
        on E: Exception do
          RaiseMsg := E.Message;
      end;
      Check('SetPosition raises when the MultiDock has controls',
        RaiseMsg <> '', 'no exception raised');
      Check('Position unchanged after the failed set',
        MD.Position = dpxLeft);

      { Request-dock rejection: only dockable panels are accepted }
      Check('request-dock accepts a panel', MD.ProbeAcceptsDock(P1));
      Check('request-dock rejects a non-panel',
        not MD.ProbeAcceptsDock(Bar));

      { Panel component surface }
      Check('ShowCaption defaults True', P1.ShowCaption);
      Check('ShowCaptionWhenDocked defaults True',
        P1.ShowCaptionWhenDocked);
      Check('panel toolbar created', Assigned(P1.Toolbar));
      Check('panel options created', Assigned(P1.Options));
      Check('caption panel size positive', P1.CaptionPanelSize.Y > 0,
        'got ' + IntToStr(P1.CaptionPanelSize.Y));
      Check('panel is resizable', P1.IsResizable);

      LogLine('--- dockPos ordering ---');

      MD.UpdateDockablePanelsDockPos;
      Pump(2);
      Check('panel 1 DockPos = 0', P1.DockPos = 0,
        'got ' + IntToStr(P1.DockPos));
      Check('panels ordered by DockPos', P1.DockPos < P2.DockPos,
        'P1=' + IntToStr(P1.DockPos) + ' P2=' + IntToStr(P2.DockPos));

      LogLine('--- NC carve (docked panel) ---');

      { The panel's WMNCCalcSize handler carves DockedBorderSize off
        every side (same pattern as the base dockable window). }
      GetWindowRect(P1.Handle, WR);
      GetClientRect(P1.Handle, RC);
      LogLine('diag: P1 window=' + IntToStr(WR.Right - WR.Left) + 'x' +
        IntToStr(WR.Bottom - WR.Top) + ' client=' +
        IntToStr(RC.Right - RC.Left) + 'x' +
        IntToStr(RC.Bottom - RC.Top) + ' border=' +
        IntToStr(P1.DockedBorderSize));
      Check('docked panel NC carve = 2 x DockedBorderSize',
        (Abs(((WR.Right - WR.Left) - (RC.Right - RC.Left)) -
          2 * P1.DockedBorderSize) <= 1) and
        (Abs(((WR.Bottom - WR.Top) - (RC.Bottom - RC.Top)) -
          2 * P1.DockedBorderSize) <= 1),
        'dw=' + IntToStr((WR.Right - WR.Left) - (RC.Right - RC.Left)) +
        ' dh=' + IntToStr((WR.Bottom - WR.Top) - (RC.Bottom - RC.Top)) +
        ' expect ' + IntToStr(2 * P1.DockedBorderSize));

      LogLine('--- min/max/restore ---');

      { NOTE: both panels have Stretch=True (the legacy design ctor default).
        ATB keeps the FIRST stretch panel at its minimum strip height and
        lets the LAST stretch panel fill the remainder, so in this dock
        P1 is the 32px strip and P2 the 448px fill. Minimize is therefore
        exercised on P2: it shrinks to the strip and its sibling (P1)
        absorbs the freed space via CubxResizePanel. }
      P1.OnWindowStateChanged := @Listener.OnPanelStateChanged;
      P2.OnWindowStateChanged := @Listener.OnPanelStateChanged;
      H1 := P1.Height;
      H2 := P2.Height;
      LogLine('diag: heights H1=' + IntToStr(H1) + ' H2=' +
        IntToStr(H2) + ' caption=' + IntToStr(P1.CaptionPanelSize.Y));

      Check('minimize returns True', P2.Minimize);
      Check('panel 2 minimized', P2.Minimized);
      Check('state change wsMinimized',
        Listener.LastWindowState = wsMinimized);
      Check('minimized panel shrank', P2.Height < H2,
        'H2=' + IntToStr(H2) + ' now=' + IntToStr(P2.Height));
      Check('sibling absorbed the space', P1.Height > H1 + 20,
        'H1=' + IntToStr(H1) + ' now=' + IntToStr(P1.Height));
      Pump(2);
      Check('still minimized after pump', P2.Minimized,
        'H=' + IntToStr(P2.Height));

      Check('restore returns True', P2.Restore);
      Check('panel 2 not minimized', not P2.Minimized);
      Check('state change wsNormal',
        Listener.LastWindowState = wsNormal);
      Check('height restored (P1)', Abs(P1.Height - H1) <= 4,
        'expect ' + IntToStr(H1) + ' got ' + IntToStr(P1.Height));
      Check('height restored (P2)', Abs(P2.Height - H2) <= 4,
        'expect ' + IntToStr(H2) + ' got ' + IntToStr(P2.Height));

      Check('SizeToggle(True) maximizes', P1.SizeToggle(True));
      Check('panel 1 maximized', P1.Maximized);
      Check('sibling minimized by the maximize', P2.Minimized);
      { NOTE: the maximized panel fills the dock MINUS the minimized
        sibling's strip (480 - 32 = 448 here), so the meaningful
        invariant is the tiling of the dock, not "height = dock height". }
      Check('maximized tiling: heights sum to dock height',
        Abs((P1.Height + P2.Height) - MD.Height) <= 4,
        'dock=' + IntToStr(MD.Height) + ' P1=' + IntToStr(P1.Height) +
        ' P2=' + IntToStr(P2.Height));
      Check('state change wsMaximized',
        Listener.LastWindowState = wsMaximized);

      Check('SizeToggle(True) restores', P1.SizeToggle(True));
      Check('panel 1 not maximized', not P1.Maximized);
      Check('sibling restored', not P2.Minimized);
      Check('heights back after maximize-restore (P1)',
        Abs(P1.Height - H1) <= 8,
        'expect ' + IntToStr(H1) + ' got ' + IntToStr(P1.Height));
      Check('heights back after maximize-restore (P2)',
        Abs(P2.Height - H2) <= 8,
        'expect ' + IntToStr(H2) + ' got ' + IntToStr(P2.Height));

      { SizeToggle(False) on a minimized panel restores it. Retargeted to
        P2 (the fill panel): minimizing P1, already at strip height, would
        be a geometric no-op. }
      Check('P2 minimized for the toggle test', P2.Minimize);
      Check('SizeToggle(False) restores a minimized panel',
        P2.SizeToggle(False));
      Check('panel 2 normal again', not P2.Minimized);
      Check('heights back after toggle-restore (P2)',
        Abs(P2.Height - H2) <= 4,
        'expect ' + IntToStr(H2) + ' got ' + IntToStr(P2.Height));

      { A lone panel cannot maximize or minimize }
      Check('lone panel cannot maximize', not P3.Maximize);
      Check('lone panel cannot minimize', not P3.Minimize);

      LogLine('--- NC hit-test: split-resize edges ---');

      GetWindowRect(P1.Handle, R1);
      GetWindowRect(P2.Handle, R2);
      LogLine('diag: P1 rect=' + IntToStr(R1.Left) + ',' +
        IntToStr(R1.Top) + '-' + IntToStr(R1.Right) + ',' +
        IntToStr(R1.Bottom) + ' P2 rect=' + IntToStr(R2.Left) + ',' +
        IntToStr(R2.Top) + '-' + IntToStr(R2.Right) + ',' +
        IntToStr(R2.Bottom) + ' EffPos P1=' +
        IntToStr(P1.EffectiveDockPos) + ' P2=' +
        IntToStr(P2.EffectiveDockPos) + ' border=' +
        IntToStr(P1.DockedBorderSize));

      { P1 bottom edge: P1 is not the last panel -> split-resize-bottom }
      Pt.X := (R1.Left + R1.Right) div 2;
      Pt.Y := R1.Bottom - 1;
      Hit := SendMessage(P1.Handle, WM_NCHITTEST, 0,
        MAKELPARAM(Pt.X, Pt.Y));
      Check('P1 bottom edge = split-resize-bottom',
        Hit = HT_DP_SPLITRESIZEBOTTOM, 'got ' + IntToStr(Hit));

      { P1 top edge: P1 is the first panel -> no split-resize code }
      Pt.Y := R1.Top + 1;
      Hit := SendMessage(P1.Handle, WM_NCHITTEST, 0,
        MAKELPARAM(Pt.X, Pt.Y));
      Check('P1 top edge = no split code (first panel)',
        not (Hit in [HT_DP_SPLITRESIZELEFT..HT_DP_SPLITRESIZEBOTTOM]),
        'got ' + IntToStr(Hit));

      { P2 top edge: P2 is not the first panel -> split-resize-top }
      if P2.EffectiveDockPos > 0 then
      begin
        Pt.X := (R2.Left + R2.Right) div 2;
        Pt.Y := R2.Top + 1;
        Hit := SendMessage(P2.Handle, WM_NCHITTEST, 0,
          MAKELPARAM(Pt.X, Pt.Y));
        Check('P2 top edge = split-resize-top',
          Hit = HT_DP_SPLITRESIZETOP, 'got ' + IntToStr(Hit));
      end
      else
        LogLine('diag: P2 EffectiveDockPos = 0, ' +
          'skipping the P2 top-edge check');

      LogLine('--- splitter ---');

      Check('splitter IsVertical', Split.IsVertical);
      Check('splitter grip rect valid',
        Split.GripRect.Right > Split.GripRect.Left,
        'grip=' + IntToStr(Split.GripRect.Left) + ',' +
        IntToStr(Split.GripRect.Top) + '-' +
        IntToStr(Split.GripRect.Right) + ',' +
        IntToStr(Split.GripRect.Bottom));
      Check('splitter not minimized initially', not Split.Minimized,
        'MD.Width=' + IntToStr(MD.Width));

      { Grip hot-track (no button held) }
      Split.ProbeHoverMove(2, Split.Height div 2);
      Check('grip hover on', Split.MouseOverGrip);
      Split.ProbeHoverMove(2, 2);
      Check('grip hover off', not Split.MouseOverGrip);

      { Drag +30 from the grip centre }
      W0 := MD.Width;
      Moved0 := Listener.MovedCount;
      Split.OnMoved := @Listener.OnSplitterMoved;

      Split.ProbeMouseDown(2, Split.Height div 2);
      Split.ProbeMouseMove(32, Split.Height div 2);
      Split.ProbeMouseUp(32, Split.Height div 2);
      Pump(2);
      Check('drag +30 widens the MultiDock', MD.Width = W0 + 30,
        'W0=' + IntToStr(W0) + ' now=' + IntToStr(MD.Width));
      Check('panels follow the MultiDock width',
        (Abs(P1.Width - MD.Width) <= 1) and (Abs(P2.Width - MD.Width) <= 1),
        'MD=' + IntToStr(MD.Width) + ' P1=' + IntToStr(P1.Width) +
        ' P2=' + IntToStr(P2.Width));
      Check('splitter not moving after the drag', not Split.Moving);
      Check('OnMoved fired', Listener.MovedCount > Moved0,
        'count=' + IntToStr(Listener.MovedCount));

      { Drag -30 back }
      Split.ProbeMouseDown(2, Split.Height div 2);
      Split.ProbeMouseMove(-28, Split.Height div 2);
      Split.ProbeMouseUp(-28, Split.Height div 2);
      Pump(2);
      Check('drag -30 restores the MultiDock width', MD.Width = W0,
        'now=' + IntToStr(MD.Width));

      { OnMoving clamp: the handler caps the new size }
      Listener.ClampTo := W0 + 10;
      Split.OnMoving := @Listener.OnSplitterMoving;
      Split.ProbeMouseDown(2, Split.Height div 2);
      Split.ProbeMouseMove(32, Split.Height div 2);
      Split.ProbeMouseUp(32, Split.Height div 2);
      Pump(2);
      Check('OnMoving clamps the drag', MD.Width = W0 + 10,
        'now=' + IntToStr(MD.Width));
      Split.OnMoving := nil;
      Listener.ClampTo := 0;

      { ChangeSplitControlSize clamps to MinSize }
      Split.MinSize := 60;
      Split.ChangeSplitControlSize(10);
      Pump(2);
      Check('ChangeSplitControlSize clamps to MinSize', MD.Width = 60,
        'now=' + IntToStr(MD.Width));
      Split.MinSize := 0;
      MD.Width := W0;  { direct restore; the alLeft relayout follows }
      Pump(2);

      { Minimize captures the current control width as the restore pos }
      Split.Minimize;
      Pump(2);
      Check('splitter minimize -> MultiDock width 0', MD.Width = 0,
        'now=' + IntToStr(MD.Width));
      Check('splitter reports minimized', Split.Minimized,
        'MD.Width=' + IntToStr(MD.Width));
      Check('restore pos captured', Split.ProbeRestorePos = W0,
        'got ' + IntToStr(Split.ProbeRestorePos));
      Split.Restore;
      Pump(2);
      Check('splitter restore -> width back', MD.Width = W0,
        'now=' + IntToStr(MD.Width));
      Check('splitter not minimized after restore', not Split.Minimized);

      { Toggle = minimize + restore }
      Split.Toggle;
      Pump(2);
      Check('toggle minimizes', Split.Minimized and (MD.Width = 0),
        'min=' + BoolToStr(Split.Minimized, True) +
        ' W=' + IntToStr(MD.Width));
      Split.Toggle;
      Pump(2);
      Check('toggle restores', (not Split.Minimized) and (MD.Width = W0),
        'min=' + BoolToStr(Split.Minimized, True) +
        ' W=' + IntToStr(MD.Width));

      LogLine('--- floating round-trip ---');

      P1.Floating := True;
      Pump(3);
      Check('panel floats', P1.Floating);
      Check('floating parent is the skin class',
        P1.Parent is TCubxSkinFloatingWindowParent,
        'parent=' + P1.Parent.ClassName);
      LogLine('diag: floating size ' + IntToStr(P1.Width) + 'x' +
        IntToStr(P1.Height));

      { Re-dock: Floating := False may re-dock to the last dock; if not,
        parent the panel back explicitly. }
      P1.Floating := False;
      Pump(3);
      if not P1.Docked then
      begin
        LogLine('diag: not re-docked by Floating := False, ' +
          'parenting to the MultiDock');
        P1.Parent := MD;
        Pump(3);
      end;
      Check('panel re-docked', P1.Docked and (P1.CurrentDock = MD),
        'docked=' + BoolToStr(P1.Docked, True));
      Check('floating client width remembered',
        P1.FloatingClientWidth > 0,
        'got ' + IntToStr(P1.FloatingClientWidth));

      LogLine('--- INI round-trip ---');

      { Normalize: known MultiDock width + splitter restore pos }
      MD.Width := W0;
      Pump(2);
      Split.Minimize;  { captures FRestorePos := MD.Width }
      Split.Restore;
      Pump(2);
      Check('restore pos normalized', Split.ProbeRestorePos = W0,
        'got ' + IntToStr(Split.ProbeRestorePos));

      MD.UpdateDockablePanelsDockPos;
      Pump(2);
      SavedDockPos1 := P1.DockPos;
      LogLine('diag: save state MD=' + IntToStr(MD.Width) + 'x' +
        IntToStr(MD.Height) + ' P1.DockPos=' + IntToStr(SavedDockPos1));

      IniPath := IncludeTrailingPathDelimiter(
        ExtractFilePath(ParamStr(0))) + 'DockPanelsProbe.ini';
      SysUtils.DeleteFile(IniPath);  { qualify: Windows has a PChar version }
      CubxDockPanelIniSavePositions(Frm, IniPath, 'ProbeDP_');
      Check('ini file written', FileExists(IniPath));

      if FileExists(IniPath) then
      begin
        Ini := TIniFile.Create(IniPath);
        try
          Check('ini: MultiDock width saved',
            Ini.ReadInteger('ProbeDP_ProbeMultiDock',
              'MultiDockWidth', -1) = MD.Width,
            'got ' + IntToStr(Ini.ReadInteger('ProbeDP_ProbeMultiDock',
              'MultiDockWidth', -1)) + ' expect ' +
              IntToStr(MD.Width));
          Check('ini: MultiDock height saved',
            Ini.ReadInteger('ProbeDP_ProbeMultiDock',
              'MultiDockHeight', -1) = MD.Height,
            'got ' + IntToStr(Ini.ReadInteger('ProbeDP_ProbeMultiDock',
              'MultiDockHeight', -1)) + ' expect ' +
              IntToStr(MD.Height));
          Check('ini: MultiDock2 width saved',
            Ini.ReadInteger('ProbeDP_ProbeMultiDock2',
              'MultiDockWidth', -1) = MD2.Width,
            'got ' + IntToStr(Ini.ReadInteger('ProbeDP_ProbeMultiDock2',
              'MultiDockWidth', -1)) + ' expect ' +
              IntToStr(MD2.Width));
          Check('ini: splitter restore pos saved',
            Ini.ReadInteger('ProbeDP_ProbeSplitter',
              'SplitterRestorePos', -1) = W0,
            'got ' + IntToStr(Ini.ReadInteger('ProbeDP_ProbeSplitter',
              'SplitterRestorePos', -1)) + ' expect ' + IntToStr(W0));
          Check('ini: panel 1 docked to the MultiDock',
            Ini.ReadString('ProbeDP_ProbePanel1', 'DockedTo', '') =
            'ProbeMultiDock',
            'got ''' +
            Ini.ReadString('ProbeDP_ProbePanel1', 'DockedTo', '') + '''');
          Check('ini: panel 1 DockPos saved',
            Ini.ReadInteger('ProbeDP_ProbePanel1', 'DockPos', -999) =
            SavedDockPos1,
            'got ' + IntToStr(Ini.ReadInteger('ProbeDP_ProbePanel1',
              'DockPos', -999)) + ' expect ' +
              IntToStr(SavedDockPos1));
        finally
          Ini.Free;
        end;
      end;

      { Change the live state, then reload }
      MD.Width := W0 + 80;
      Split.Minimize;  { FRestorePos := W0 + 80 }
      Split.Restore;   { width stays W0 + 80 }
      Pump(2);
      Check('in-memory state changed',
        (Split.ProbeRestorePos = W0 + 80) and (MD.Width = W0 + 80),
        'restore=' + IntToStr(Split.ProbeRestorePos) +
        ' W=' + IntToStr(MD.Width));

      CubxDockPanelIniLoadPositions(Frm, IniPath, 'ProbeDP_');
      Pump(3);

      Check('load restores the MultiDock width', MD.Width = W0,
        'got ' + IntToStr(MD.Width) + ' expect ' + IntToStr(W0));
      Check('load restores the splitter restore pos',
        Split.ProbeRestorePos = W0,
        'got ' + IntToStr(Split.ProbeRestorePos));
      Check('panels still docked after load',
        P1.Docked and P2.Docked and P3.Docked and
        (P1.CurrentDock = MD) and (P3.CurrentDock = MD2),
        'P1=' + BoolToStr(P1.Docked, True) +
        ' P2=' + BoolToStr(P2.Docked, True) +
        ' P3=' + BoolToStr(P3.Docked, True));
      Check('panel 1 visible after load', P1.Visible);
      Check('panel 1 DockPos reloaded', P1.DockPos = SavedDockPos1,
        'got ' + IntToStr(P1.DockPos) + ' saved ' +
        IntToStr(SavedDockPos1));
      Check('splitter still adjacent to the MultiDock',
        Abs(Split.Left - MD.Width) <= 1,
        'split=' + IntToStr(Split.Left) + ' MD=' +
        IntToStr(MD.Width));

      LogLine('--- summary ---');
      if FailCount = 0 then
        LogLine('ALL CHECKS PASSED')
      else
        LogLine(IntToStr(FailCount) + ' CHECK(S) FAILED');

      Log.SaveToFile(IncludeTrailingPathDelimiter(
        ExtractFilePath(ParamStr(0))) + 'DockPanelsProbe.log');
    finally
      Frm.Free;
    end;
  finally
    Listener.Free;
  end;
end;

begin
  Log := TStringList.Create;
  try
    LogLine('DockPanelsProbe ' + FormatDateTime('yyyy-mm-dd hh:nn:ss',
      Now));
    LogLine('DPI (screen): ' + IntToStr(CubxGetScreenDPI));
    try
      Application.Initialize;
      RunProbe;
    except
      on E: Exception do
      begin
        { Log and stop quietly - re-raising would pop the widgetset's
          exception dialog and block the probe. }
        Inc(FailCount);
        LogLine('EXCEPTION: ' + E.ClassName + ': ' + E.Message);
      end;
    end;
    if FailCount > 0 then
      ExitCode := 1;
  finally
    Log.Free;
  end;
end.