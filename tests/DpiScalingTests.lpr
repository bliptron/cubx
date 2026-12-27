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

{ DpiScalingTests - runtime validation of the DPI scaling surface
  (CubxDpi.pas): the process-awareness opt-in, the screen/monitor DPI
  queries, the pure scaling math (CubxScaleDPI / CubxScaleSize /
  CubxScaleDPIForWindow), the control DPI resolution (handle-less vs
  handled vs non-window) and a simulated monitor-move rescale
  (CubxApplyDpiToControl geometry + font + the no-op guards).

  Same harness pattern as the tests/ probes: a real form is shown
  briefly, the checks run synchronously and PASS/FAIL lines are logged
  to stdout and DpiScalingTests.log next to the exe. Exit code:
  0 = all checks passed, 1 = failures/exception. It terminates by
  itself. }

program DpiScalingTests;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Classes, Controls, StdCtrls, SysUtils, CubxDpi;

const
  CUBX_TEST_FORM_W = 640;
  CUBX_TEST_FORM_H = 480;

var
  Log: TStringList;
  FailCount: Integer = 0;

procedure LogLine(const S: String);
begin
  Log.Add(S);
  Writeln(S);
  { Save incrementally so a crash/hang still leaves the progress on disk }
  Log.SaveToFile(IncludeTrailingPathDelimiter(
    ExtractFilePath(ParamStr(0))) + 'DpiScalingTests.log');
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
  { Rescale-event holder: the event type is the descendant hook (the
    runtime itself never fires it), so the test verifies the
    method-pointer signature is assignable and delivers its arguments. }
  TCubxDpiEventHolder = class(TComponent)
  public
    FiredOld: Integer;
    FiredNew: Integer;
    procedure Rescale(Sender: TObject; OldDpi, NewDpi: Integer);
  end;

  { A non-window TControl (TGraphicControl descendant) for the
    CubxGetControlDPI non-TWinControl branch. }
  TCubxDpiNonWindowControl = class(TGraphicControl)
  end;

procedure TCubxDpiEventHolder.Rescale(Sender: TObject;
  OldDpi, NewDpi: Integer);
begin
  FiredOld := OldDpi;
  FiredNew := NewDpi;
end;

procedure RunTests;
var
  Frm: TCustomForm;
  Btn: TButton;
  NW: TCubxDpiNonWindowControl;
  Holder: TCubxDpiEventHolder;
  Ev: TCubxDpiRescaleEvent;
  ScreenDpi, MonitorDpi, W, H: Integer;
  L0, T0, W0, H0, Size0, Height0: Integer;
  Msg: String;

  procedure Pump(N: Integer);
  var
    K: Integer;
  begin
    for K := 1 to N do
      Application.ProcessMessages;
  end;

begin
  { --- process DPI awareness --- }
  LogLine('--- process DPI awareness ---');

  { NOTE: the test exe ships without a DPI manifest, so the process
    starts unaware; the opt-in below is then the first awareness call. }
  Check('CubxGetScreenDPI positive (pre-awareness)',
    CubxGetScreenDPI > 0, 'got ' + IntToStr(CubxGetScreenDPI));
  Check('CubxSetProcessDpiAwareness returns True',
    CubxSetProcessDpiAwareness(True));

  { NOTE: CubxIsProcessDpiAware is the documented stub (the definitive
    platform query is unavailable on the pinned compiler); it reports
    False - the opt-in above is the authoritative path. Logged, not
    asserted, so a future real implementation does not break the test. }
  LogLine('diag: CubxIsProcessDpiAware = ' +
    BoolToStr(CubxIsProcessDpiAware, True));

  { --- DPI queries --- }
  LogLine('--- DPI queries ---');
  ScreenDpi := CubxGetScreenDPI;
  LogLine('diag: screen DPI = ' + IntToStr(ScreenDpi));
  Check('CubxGetScreenDPI positive (post-awareness)', ScreenDpi > 0);

  { Handle-less window: the documented fallback is the base DPI. }
  Check('CubxGetMonitorDPI(0) = base DPI',
    CubxGetMonitorDPI(0) = CUBX_BASE_DPI,
    'got ' + IntToStr(CubxGetMonitorDPI(0)));

  { --- pure scaling math --- }
  LogLine('--- scaling math ---');
  Check('CubxScaleDPI identity (96->96)', CubxScaleDPI(100, 96, 96) = 100);
  Check('CubxScaleDPI 96->192 doubles', CubxScaleDPI(100, 96, 192) = 200);
  Check('CubxScaleDPI 192->96 halves', CubxScaleDPI(100, 192, 96) = 50);
  Check('CubxScaleDPI zero value stays zero', CubxScaleDPI(0, 96, 192) = 0);
  Check('CubxScaleDPI non-positive FromDpi is identity',
    CubxScaleDPI(100, 0, 192) = 100);
  Check('CubxScaleDPI non-positive ToDpi is identity',
    CubxScaleDPI(100, 96, -1) = 100);
  Check('CubxScaleDPI MulDiv rounding (97, 96->192)',
    CubxScaleDPI(97, 96, 192) = 194,
    'got ' + IntToStr(CubxScaleDPI(97, 96, 192)));
  Check('CubxScaleDPI MulDiv rounding (101, 96->192)',
    CubxScaleDPI(101, 96, 192) = 202,
    'got ' + IntToStr(CubxScaleDPI(101, 96, 192)));

  W := 100; H := 50;
  CubxScaleSize(W, H, 96, 192);
  Check('CubxScaleSize scales both dimensions', (W = 200) and (H = 100),
    'got ' + IntToStr(W) + 'x' + IntToStr(H));
  W := 100; H := 50;
  CubxScaleSize(W, H, 0, 192);
  Check('CubxScaleSize non-positive FromDpi is identity',
    (W = 100) and (H = 50));

  { Handle-less window convenience overload: falls back to the base DPI,
    so the value passes through unchanged. }
  Check('CubxScaleDPIForWindow(100, 0) identity via the base-DPI fallback',
    CubxScaleDPIForWindow(100, 0) = 100,
    'got ' + IntToStr(CubxScaleDPIForWindow(100, 0)));

  { --- control DPI resolution --- }
  LogLine('--- control DPI ---');
  Check('CubxGetControlDPI(nil) = screen DPI',
    CubxGetControlDPI(nil) = ScreenDpi,
    'got ' + IntToStr(CubxGetControlDPI(nil)));

  Frm := TCustomForm.CreateNew(nil);
  try
    Frm.Caption := 'DpiScalingTests';
    Frm.Position := poScreenCenter;
    Frm.Width := CUBX_TEST_FORM_W;
    Frm.Height := CUBX_TEST_FORM_H;

    Btn := TButton.Create(Frm);
    Btn.Name := 'DpiTestButton';
    { Handle-less: the documented fallback is the screen DPI. }
    Check('handle-less control resolves the screen DPI',
      CubxGetControlDPI(Btn) = ScreenDpi,
      'got ' + IntToStr(CubxGetControlDPI(Btn)));

    { Non-window TControl: the same fallback without a handle test. }
    NW := TCubxDpiNonWindowControl.Create(Frm);
    NW.Name := 'DpiNonWindowControl';
    Check('non-window TControl resolves the screen DPI',
      CubxGetControlDPI(NW) = ScreenDpi,
      'got ' + IntToStr(CubxGetControlDPI(NW)));

    Frm.Show;
    Pump(3);

    { Handled control: the monitor DPI of its window. }
    Btn.Parent := Frm;
    Btn.SetBounds(10, 20, 100, 50);
    Pump(3);
    Check('control handle allocated', Btn.HandleAllocated);
    MonitorDpi := CubxGetControlDPI(Btn);
    LogLine('diag: handled control DPI = ' + IntToStr(MonitorDpi));
    Check('handled control resolves a positive monitor DPI',
      MonitorDpi > 0, 'got ' + IntToStr(MonitorDpi));

    { --- simulated monitor-move rescale --- }
    LogLine('--- simulated monitor move ---');

    { Rescale-event type: assignable + argument delivery. }
    Holder := TCubxDpiEventHolder.Create(nil);
    try
      Ev := @Holder.Rescale;
      Check('TCubxDpiRescaleEvent method pointer assignable',
        Assigned(Ev));
      Ev(Holder, 96, 192);
      Check('rescale handler receives the DPI pair',
        (Holder.FiredOld = 96) and (Holder.FiredNew = 192),
        'got ' + IntToStr(Holder.FiredOld) + '->' +
        IntToStr(Holder.FiredNew));
    finally
      Holder.Free;
    end;

    { Geometry up/down-scale (96 -> 192 -> 96). }
    Btn.SetBounds(10, 20, 100, 50);
    CubxApplyDpiToControl(Btn, 96, 192);
    Check('up-scale doubles the bounds',
      (Btn.Left = 20) and (Btn.Top = 40) and
      (Btn.Width = 200) and (Btn.Height = 100),
      'got ' + IntToStr(Btn.Left) + ',' + IntToStr(Btn.Top) + ',' +
      IntToStr(Btn.Width) + 'x' + IntToStr(Btn.Height));
    CubxApplyDpiToControl(Btn, 192, 96);
    Check('down-scale restores the bounds',
      (Btn.Left = 10) and (Btn.Top = 20) and
      (Btn.Width = 100) and (Btn.Height = 50),
      'got ' + IntToStr(Btn.Left) + ',' + IntToStr(Btn.Top) + ',' +
      IntToStr(Btn.Width) + 'x' + IntToStr(Btn.Height));

    { NOTE: the LCL font keeps Size and Height as mutually exclusive
      defining parameters - setting one stores the other as a negative
      derived marker (the height setter stores the negative point
      equivalent, and vice versa). The helper's positive-value guards
      therefore scale whichever parameter defines the font and leave
      the marker alone; the test exercises one defining parameter per
      scenario. }

    { Size-defined font: up/down-scale. }
    Btn.Font.Size := 10;
    CubxApplyDpiToControl(Btn, 96, 192);
    Check('up-scale doubles the Size-defined font size',
      Btn.Font.Size = 20, 'got ' + IntToStr(Btn.Font.Size));
    CubxApplyDpiToControl(Btn, 192, 96);
    Check('down-scale restores the Size-defined font size',
      Btn.Font.Size = 10, 'got ' + IntToStr(Btn.Font.Size));

    { Height-defined font: up/down-scale. }
    Btn.Font.Height := 24;
    CubxApplyDpiToControl(Btn, 96, 192);
    Check('up-scale doubles the Height-defined font height',
      Btn.Font.Height = 48, 'got ' + IntToStr(Btn.Font.Height));
    CubxApplyDpiToControl(Btn, 192, 96);
    Check('down-scale restores the Height-defined font height',
      Btn.Font.Height = 24, 'got ' + IntToStr(Btn.Font.Height));

    { The font floor: a down-scale below 1 clamps to 1. }
    Btn.Font.Size := 1;
    CubxApplyDpiToControl(Btn, 192, 96);
    Check('font floor clamps the size to 1', Btn.Font.Size >= 1,
      'got ' + IntToStr(Btn.Font.Size));
    Btn.Font.Height := 1;
    CubxApplyDpiToControl(Btn, 192, 96);
    Check('font floor clamps the height to 1', Btn.Font.Height >= 1,
      'got ' + IntToStr(Btn.Font.Height));

    { No-op guards. }
    Btn.Font.Height := 24;
    L0 := Btn.Left; T0 := Btn.Top; W0 := Btn.Width; H0 := Btn.Height;
    Size0 := Btn.Font.Size; Height0 := Btn.Font.Height;
    CubxApplyDpiToControl(Btn, 96, 96);
    Check('equal DPI is a no-op',
      (Btn.Left = L0) and (Btn.Top = T0) and (Btn.Width = W0) and
      (Btn.Height = H0) and (Btn.Font.Size = Size0) and
      (Btn.Font.Height = Height0));
    CubxApplyDpiToControl(Btn, 0, 192);
    Check('non-positive OldDpi is a no-op',
      (Btn.Width = W0) and (Btn.Font.Size = Size0));
    CubxApplyDpiToControl(Btn, 192, 0);
    Check('non-positive NewDpi is a no-op',
      (Btn.Width = W0) and (Btn.Font.Size = Size0));
    Msg := '';
    try
      CubxApplyDpiToControl(nil, 96, 192);
    except
      on E: Exception do
        Msg := E.ClassName + ': ' + E.Message;
    end;
    Check('nil control does not raise', Msg = '', Msg);

    LogLine('--- summary ---');
    if FailCount = 0 then
      LogLine('ALL CHECKS PASSED')
    else
      LogLine(IntToStr(FailCount) + ' CHECK(S) FAILED');

    Log.SaveToFile(IncludeTrailingPathDelimiter(
      ExtractFilePath(ParamStr(0))) + 'DpiScalingTests.log');
  finally
    Frm.Free;
  end;
end;

begin
  Log := TStringList.Create;
  try
    LogLine('DpiScalingTests ' + FormatDateTime('yyyy-mm-dd hh:nn:ss',
      Now));
    try
      Application.Initialize;
      RunTests;
    except
      on E: Exception do
      begin
        { Log and stop quietly - re-raising would pop the widgetset's
          exception dialog and block the test. }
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
