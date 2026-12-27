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

{ DockNCProbe - runtime validation of the dock engine's non-client
  interaction layer (see the architecture notes).

  The LCL win32 widgetset drops several NC messages before they reach a
  control's message map; CubxDock compensates with a WndProc subclass
  (CubxNCWndProc). This probe builds a minimal dock + dockable windows,
  then exercises the NC paths synchronously (SendMessage/Perform) and
  logs PASS/FAIL lines to stdout and DockNCProbe.log next to the exe.

  It briefly shows a window on the desktop and terminates by itself. }

program DockNCProbe;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Classes, Controls, SysUtils, IniFiles, Windows,
  LCLType, LMessages, CubxDpi, CubxCommon, CubxItem, CubxHook, CubxDock;

const
  { Custom NC hit codes (must match CubxDock's implementation) }
  HT_CUBXDOCK_BORDER = 2000;
  HT_CUBXDOCK_CLOSE = 2001;
  HT_CUBXDOCK_CAPTION = 2002;

var
  Log: TStringList;
  FailCount: Integer = 0;

procedure LogLine(const S: String);
begin
  Log.Add(S);
  Writeln(S);
  { Save incrementally so a crash/hang still leaves the progress on disk }
  Log.SaveToFile(IncludeTrailingPathDelimiter(
    ExtractFilePath(ParamStr(0))) + 'DockNCProbe.log');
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
  { Minimal dockable window for the probe: the engine's layout hooks are
    abstract, so a trivial implementation is provided. Note: 'override'
    is REQUIRED - without it FPC treats the redeclaration as hiding and
    the abstract base method stays live (EAbstractError at runtime). }
  TCubxProbeBar = class(TCubxCustomDockableWindow)
  protected
    function DoArrange(CanMoveControls: Boolean;
      PreviousDockType: TCubxDockType; NewFloating: Boolean;
      NewDock: TCubxDock): TPoint; override;
    procedure GetBaseSize(var ASize: TPoint); override;
  end;

  { Listens for the probe bar's OnClose (events are of-object, so the
    handler must live on a component). }
  TCubxProbeListener = class(TComponent)
  public
    CloseFired: Boolean;
    procedure OnBarClose(Sender: TObject);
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

{ TCubxProbeListener }

procedure TCubxProbeListener.OnBarClose(Sender: TObject);
begin
  CloseFired := True;
end;

procedure RunProbe;
var
  Frm: TCustomForm;
  Dock: TCubxDock;
  Bar: TCubxProbeBar;
  Bar2: TCubxProbeBar;
  Bar3: TCubxProbeBar;
  FP: TCubxFloatingWindowParent;
  WR, R: TRect;
  Pt: TPoint;
  TL, BR: TPoint;
  Hit: Integer;
  Z, X, Y: Integer;
  IniPath: String;
  WasDocked: Boolean;
  I: Integer;
  Ini: TIniFile;
  CSP: TNCCalcSizeParams;
  NcRes: Integer;
  CarveOK: Boolean;

  function ClientSizeMatchesCarve(const Handle: HWND;
    const NCTopLeft, NCBottomRight: TPoint): Boolean;
  begin
    GetWindowRect(Handle, WR);
    GetClientRect(Handle, R);
    { Note: explicit parentheses - Pascal's 'and' binds tighter than '=' }
    Result :=
      ((R.Right - R.Left) =
        ((WR.Right - WR.Left) - (NCTopLeft.X + NCBottomRight.X))) and
      ((R.Bottom - R.Top) =
        ((WR.Bottom - WR.Top) - (NCTopLeft.Y + NCBottomRight.Y)));
  end;

begin
  Listener := TCubxProbeListener.Create(nil);
  try
    Frm := TCustomForm.CreateNew(nil);
    try
      Frm.Caption := 'DockNCProbe';
      Frm.Position := poScreenCenter;
      Frm.Width := 640;
      Frm.Height := 480;

      Dock := TCubxDock.Create(Frm);
      Dock.Name := 'ProbeDock';
      Dock.Parent := Frm;
      Dock.Align := alTop;
      Dock.Position := dpTop;
      Dock.Height := 60;

      Bar := TCubxProbeBar.Create(Frm);
      Bar.Name := 'ProbeBar';
      Bar.Caption := 'Probe bar';
      Bar.SetBounds(0, 0, 200, 30);
      Bar.CloseButtonWhenDocked := True;
      Bar.Parent := Dock;

      Frm.Show;
      for I := 1 to 3 do
        Application.ProcessMessages;
      Dock.ArrangeToolbars;
      for I := 1 to 3 do
        Application.ProcessMessages;

      LogLine('--- docked toolbar ---');

      { 1. NC-area carve via WM_NCCALCSIZE (subclass interception) }
      { Note: run the measurement BEFORE building the details string -
        ClientSizeMatchesCarve fills WR/R, and FPC may evaluate the string
        argument before the call argument (right-to-left), which would put
        stale rects in the details. }
      Bar.GetDockedNCArea(TL, BR, False);
      CarveOK := ClientSizeMatchesCarve(Bar.Handle, TL, BR);
      Check('NCCALCSIZE carve (docked)', CarveOK,
        'window=' + IntToStr(WR.Right - WR.Left) + 'x' +
        IntToStr(WR.Bottom - WR.Top) + ' client=' +
        IntToStr(R.Right - R.Left) + 'x' + IntToStr(R.Bottom - R.Top) +
        ' NC=' + IntToStr(TL.X + BR.X) + 'x' + IntToStr(TL.Y + BR.Y));

      { Direct WM_NCCALCSIZE methodology check on the docked bar: the real
        flow carves correctly here, so a direct send must carve too. }
      LogLine('diag: WM_NCCALCSIZE=' + IntToStr(WM_NCCALCSIZE) +
        ' WM_NCHITTEST=' + IntToStr(WM_NCHITTEST));
      FillChar(CSP, SizeOf(CSP), 0);
      GetWindowRect(Bar.Handle, CSP.rgrc[0]);
      CSP.rgrc[1] := CSP.rgrc[0];
      CSP.rgrc[2] := CSP.rgrc[0];
      CSP.lpPos := nil;
      LogLine('diag: Bar real window=' +
        IntToStr(CSP.rgrc[0].Right - CSP.rgrc[0].Left) + 'x' +
        IntToStr(CSP.rgrc[0].Bottom - CSP.rgrc[0].Top) + ' NC=' +
        IntToStr(TL.X + BR.X) + 'x' + IntToStr(TL.Y + BR.Y) +
        ' handle=' + IntToStr(PtrUInt(Bar.Handle)));
      NcRes := Windows.SendMessage(Bar.Handle, WM_NCCALCSIZE, 1,
        LPARAM(@CSP));
      LogLine('diag: Bar direct NCCALCSIZE result=' + IntToStr(NcRes) +
        ' rgrc0=' + IntToStr(CSP.rgrc[0].Right - CSP.rgrc[0].Left) +
        'x' + IntToStr(CSP.rgrc[0].Bottom - CSP.rgrc[0].Top));

      { 2. Hit-test codes }
      GetWindowRect(Bar.Handle, WR);
      { Drag-handle strip: leftmost pixel column, vertical middle }
      Pt.X := WR.Left + 1;
      Pt.Y := (WR.Top + WR.Bottom) div 2;
      Hit := SendMessage(Bar.Handle, WM_NCHITTEST, 0,
        MAKELPARAM(Pt.X, Pt.Y));
      Check('WMNCHitTest border', Hit = HT_CUBXDOCK_BORDER,
        'got ' + IntToStr(Hit));

      { Client area: window middle }
      Pt.X := (WR.Left + WR.Right) div 2;
      Pt.Y := (WR.Top + WR.Bottom) div 2;
      Hit := SendMessage(Bar.Handle, WM_NCHITTEST, 0,
        MAKELPARAM(Pt.X, Pt.Y));
      Check('WMNCHitTest client', Hit = HTCLIENT,
        'got ' + IntToStr(Hit));

      { Close button (top dock): rect per GetDockedCloseButtonRect }
      Z := Bar.DragHandleSize - 3;
      X := Bar.DockedBorderSize + CubxScaleDPIForWindow(1, Bar.Handle);
      Y := Bar.DockedBorderSize;
      Pt.X := WR.Left + X + Z div 2;
      Pt.Y := WR.Top + Y + Z div 2;
      Hit := SendMessage(Bar.Handle, WM_NCHITTEST, 0,
        MAKELPARAM(Pt.X, Pt.Y));
      Check('WMNCHitTest close button', Hit = HT_CUBXDOCK_CLOSE,
        'got ' + IntToStr(Hit));

      { 3. NC hover state via WM_NCMOUSEMOVE }
      SendMessage(Bar.Handle, WM_NCMOUSEMOVE, HT_CUBXDOCK_CLOSE,
        MAKELPARAM(Pt.X, Pt.Y));
      Check('NC hover on (close)', Bar.CloseButtonHover);
      SendMessage(Bar.Handle, WM_NCMOUSEMOVE, HT_CUBXDOCK_BORDER,
        MAKELPARAM(WR.Left + 1, Pt.Y));
      Check('NC hover off', not Bar.CloseButtonHover);

      { 4. Close() fires OnClose and hides }
      Bar.OnClose := @Listener.OnBarClose;
      Bar.Close;
      Check('Close hides + OnClose',
        (not Bar.Visible) and Listener.CloseFired);

      LogLine('--- floating toolbar ---');

      { 5. Floating parent: carve, caption hit-test, NC paint path }
      LogLine('step: create Bar2');
      Bar2 := TCubxProbeBar.Create(Frm);
      Bar2.Name := 'ProbeBar2';
      Bar2.Caption := 'Float bar';
      Bar2.SetBounds(0, 0, 200, 30);
      LogLine('step: parent Bar2');
      Bar2.Parent := Dock;
      LogLine('step: arrange Bar2');
      Dock.ArrangeToolbars;
      LogLine('step: float Bar2');
      Bar2.Floating := True;
      LogLine('step: pump');
      for I := 1 to 3 do
        Application.ProcessMessages;
      LogLine('step: floating checks');

      if Bar2.Parent is TCubxFloatingWindowParent then
        FP := TCubxFloatingWindowParent(Bar2.Parent)
      else
        FP := nil;
      Check('floating parent created', FP <> nil);
      if FP <> nil then
      begin
        Bar2.GetFloatingNCArea(TL, BR);
        LogLine('diag: Bar2 size=' + IntToStr(Bar2.Width) + 'x' +
          IntToStr(Bar2.Height) + ' NC TL=' + IntToStr(TL.X) + ',' +
          IntToStr(TL.Y) + ' BR=' + IntToStr(BR.X) + ',' +
          IntToStr(BR.Y) + ' FPstyle=$' + IntToStr(GetWindowLongPtr(
            FP.Handle, GWL_STYLE) and $FFFFFFFF));
        LogLine('diag: FP LCL client=' + IntToStr(FP.ClientWidth) +
          'x' + IntToStr(FP.ClientHeight) + ' FP bounds=' +
          IntToStr(FP.Width) + 'x' + IntToStr(FP.Height));
        { Real window + client rects in one place (GetWindowRect alone hid
          whether the carve had been applied to the real window). }
        GetWindowRect(FP.Handle, WR);
        GetClientRect(FP.Handle, R);
        LogLine('diag: FP real rect=' +
          IntToStr(WR.Right - WR.Left) + 'x' +
          IntToStr(WR.Bottom - WR.Top) + ' client=' +
          IntToStr(R.Right - R.Left) + 'x' +
          IntToStr(R.Bottom - R.Top) + ' pos=' +
          IntToStr(WR.Left) + ',' + IntToStr(WR.Top));
        { Direct WM_NCCALCSIZE test: does the subclass + handler carve
          correctly when the message is delivered? }
        FillChar(CSP, SizeOf(CSP), 0);
        GetWindowRect(FP.Handle, CSP.rgrc[0]);
        CSP.rgrc[1] := CSP.rgrc[0];
        CSP.rgrc[2] := CSP.rgrc[0];
        CSP.lpPos := nil;
        LogLine('diag: FP real window=' +
          IntToStr(CSP.rgrc[0].Right - CSP.rgrc[0].Left) + 'x' +
          IntToStr(CSP.rgrc[0].Bottom - CSP.rgrc[0].Top) + ' NC=' +
          IntToStr(TL.X + BR.X) + 'x' + IntToStr(TL.Y + BR.Y) +
          ' handle=' + IntToStr(PtrUInt(FP.Handle)));
        NcRes := SendMessage(FP.Handle, WM_NCCALCSIZE, 1,
          LPARAM(@CSP));
        LogLine('diag: direct NCCALCSIZE result=' + IntToStr(NcRes) +
          ' rgrc0=' + IntToStr(CSP.rgrc[0].Right - CSP.rgrc[0].Left) +
          'x' + IntToStr(CSP.rgrc[0].Bottom - CSP.rgrc[0].Top));
        { Same sequence-the-measurement-first note as the docked check. }
        CarveOK := ClientSizeMatchesCarve(FP.Handle, TL, BR);
        Check('NCCALCSIZE carve (floating)', CarveOK,
          'window=' + IntToStr(WR.Right - WR.Left) + 'x' +
          IntToStr(WR.Bottom - WR.Top) + ' client=' +
          IntToStr(R.Right - R.Left) + 'x' + IntToStr(R.Bottom - R.Top) +
          ' NC=' + IntToStr(TL.X + BR.X) + 'x' + IntToStr(TL.Y + BR.Y) +
          ' expected window=' + IntToStr(Bar2.Width + TL.X + BR.X) + 'x' +
          IntToStr(Bar2.Height + TL.Y + BR.Y));

        GetWindowRect(FP.Handle, WR);
        { Caption strip: horizontally centered, half the caption height down }
        Pt.X := (WR.Left + WR.Right) div 2;
        Pt.Y := WR.Top + TL.Y div 2;
        Hit := SendMessage(FP.Handle, WM_NCHITTEST, 0,
          MAKELPARAM(Pt.X, Pt.Y));
        Check('WMNCHitTest caption', Hit = HT_CUBXDOCK_CAPTION,
          'got ' + IntToStr(Hit) + ' (TL.Y=' + IntToStr(TL.Y) + ')');

        { Border hit code (resizable window: any HT* border code) }
        Pt.X := WR.Left + 1;
        Pt.Y := (WR.Top + WR.Bottom) div 2;
        Hit := SendMessage(FP.Handle, WM_NCHITTEST, 0,
          MAKELPARAM(Pt.X, Pt.Y));
        Check('WMNCHitTest border (floating)',
          (Hit >= HTLEFT) and (Hit <= HTBOTTOMRIGHT),
          'got ' + IntToStr(Hit));

        { The custom NC paint path must not crash (wParam=0: no clip) }
        SendMessage(FP.Handle, WM_NCPAINT, 0, 0);
        Check('floating WM_NCPAINT handled', True);
      end;

      LogLine('--- drag loop (BeginMoving) ---');

      { 6. Caption drag: WM_NCLBUTTONDOWN enters BeginMoving's modal loop;
         a pre-posted WM_LBUTTONUP ends it deterministically. The outcome
         depends on where the physical mouse is (dock vs. float) - both
         are valid; the check is that the loop completes cleanly. }
      if FP <> nil then
      begin
        GetWindowRect(FP.Handle, WR);
        Pt.X := (WR.Left + WR.Right) div 2;
        Pt.Y := WR.Top + TL.Y div 2;
        WasDocked := Bar2.Docked;
        PostMessage(FP.Handle, WM_LBUTTONUP, 0, 0);
        SendMessage(FP.Handle, WM_NCLBUTTONDOWN, HT_CUBXDOCK_CAPTION,
          MAKELPARAM(Pt.X, Pt.Y));
        Check('caption drag completes', not Bar2.DragMode,
          'was docked=' + BoolToStr(WasDocked, True) +
          ' now docked=' + BoolToStr(Bar2.Docked, True) +
          ' floating=' + BoolToStr(Bar2.Floating, True));
        GetWindowRect(Bar2.Handle, WR);
        Check('dragged window has valid rect',
          (WR.Right > WR.Left) and (WR.Bottom > WR.Top),
          'rect=' + IntToStr(WR.Left) + ',' + IntToStr(WR.Top) +
          ' - ' + IntToStr(WR.Right) + ',' + IntToStr(WR.Bottom));
      end;

      LogLine('--- persistence (Ini round-trip) ---');

      { 7. Save/load positions through the Ini routines }
      Bar3 := TCubxProbeBar.Create(Frm);
      Bar3.Name := 'ProbeBar3';
      Bar3.Caption := 'Persist bar';
      Bar3.SetBounds(0, 0, 160, 26);
      Bar3.Parent := Dock;
      Dock.ArrangeToolbars;
      Bar3.DockPos := 10;
      Bar3.DockRow := 0;
      IniPath := IncludeTrailingPathDelimiter(
        ExtractFilePath(ParamStr(0))) + 'DockNCProbe.ini';
      SysUtils.DeleteFile(IniPath);  { qualify: Windows unit has a PChar version }
      CubxIniSavePositions(Frm, IniPath, 'Probe_');
      Check('ini file written', FileExists(IniPath));

      if FileExists(IniPath) then
      begin
        Ini := TIniFile.Create(IniPath);
        try
          Check('ini saved DockPos=10',
            Ini.ReadInteger('Probe_ProbeBar3', 'DockPos', -1) = 10,
            'got ' + IntToStr(
              Ini.ReadInteger('Probe_ProbeBar3', 'DockPos', -1)));
          Check('ini saved DockedTo=ProbeDock',
            Ini.ReadString('Probe_ProbeBar3', 'DockedTo', '') =
            'ProbeDock',
            'got ''' +
            Ini.ReadString('Probe_ProbeBar3', 'DockedTo', '') + '''');
        finally
          Ini.Free;
        end;
      end;

      Bar3.DockPos := 99;
      CubxIniLoadPositions(Frm, IniPath, 'Probe_');
      Check('reload keeps bar docked to ProbeDock',
        Bar3.Docked and (Bar3.CurrentDock = Dock) and Bar3.Visible,
        'docked=' + BoolToStr(Bar3.Docked, True) +
        ' DockPos=' + IntToStr(Bar3.DockPos));

      LogLine('--- summary ---');
      if FailCount = 0 then
        LogLine('ALL CHECKS PASSED')
      else
        LogLine(IntToStr(FailCount) + ' CHECK(S) FAILED');

      Log.SaveToFile(IncludeTrailingPathDelimiter(
        ExtractFilePath(ParamStr(0))) + 'DockNCProbe.log');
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
    LogLine('DockNCProbe ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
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
