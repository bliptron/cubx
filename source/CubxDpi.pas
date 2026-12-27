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

unit CubxDpi;

{$mode objfpc}{$H+}

interface

uses
  Windows, Controls, Graphics;

const
  { Per-Monitor v2 awareness context handle value (documented by the platform). }
  CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = THandle(-4);
  CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE   = THandle(-3);

  CUBX_BASE_DPI = 96;

type
  { DPI rescale callback signature: receives the old and new DPI on a
    monitor transition. }
  TCubxDpiRescaleEvent = procedure(Sender: TObject; OldDpi, NewDpi: Integer)
    of object;

{ Process-level DPI awareness.

  CubxSetProcessDpiAwareness opts the process into per-monitor v2 DPI
  awareness. The platform entry points are resolved dynamically because
  they may be absent on older systems. Returns True when awareness was
  (or already is) at least per-monitor aware. }
function CubxSetProcessDpiAwareness(PerMonitorV2: Boolean = True): Boolean;

{ True when the process runs with per-monitor DPI awareness. }
function CubxIsProcessDpiAware: Boolean;

{ DPI of the monitor the given window is on. Falls back to the primary
  screen DPI when the window has no handle yet or the platform call is
  unavailable. }
function CubxGetMonitorDPI(AWindow: HWND): Integer;

{ DPI of the primary screen (device pixels per inch). }
function CubxGetScreenDPI: Integer;

{ Scales an unscaled (96 DPI basis) value to the target DPI. }
function CubxScaleDPI(Value: Integer; FromDpi, ToDpi: Integer): Integer;

{ Convenience overload: scale from the DPI of the given window to Value. }
function CubxScaleDPIForWindow(Value: Integer; AWindow: HWND): Integer;

{ DPI currently in effect for a control (monitor DPI when it has a
  handle, otherwise the primary screen DPI). }
function CubxGetControlDPI(AControl: TControl): Integer;

{ Rescales a control's geometry and font for a DPI transition (e.g. a
  WM_DPICHANGED move between monitors). Custom-drawn descendants should
  re-measure in their paint code; the helper takes care of
  size/position/font math and invalidation. }
procedure CubxApplyDpiToControl(AControl: TControl; OldDpi, NewDpi: Integer);

{ Rescales an arbitrary unscaled size pair. }
procedure CubxScaleSize(var AWidth, AHeight: Integer; FromDpi, ToDpi: Integer);

implementation

{ Not present in the platform unit of the pinned compiler: declare locally. }
function SetProcessDPIAware: Boolean; stdcall; external 'user32.dll'
  name 'SetProcessDPIAware';

type
  TSetProcessDpiAwarenessContextFunc = function(Context: THandle): Boolean; stdcall;
  TGetDpiForWindowFunc = function(HWND: HWND): UINT; stdcall;
  TGetProcessDpiAwarenessFunc = function(hProcess: THandle;
    var Awareness: Integer): HRESULT; stdcall;
  TIsProcessDPIAwareFunc = function: BOOL; stdcall;

function LoadUser32Proc(const ProcName: PChar): Pointer;
var
  Lib: HMODULE;
begin
  Result := nil;
  Lib := GetModuleHandle('user32.dll');
  if Lib = 0 then
    Lib := LoadLibrary('user32.dll');
  if Lib <> 0 then
    Result := GetProcAddress(Lib, ProcName);
end;

function CubxSetProcessDpiAwareness(PerMonitorV2: Boolean): Boolean;
var
  Fn: TSetProcessDpiAwarenessContextFunc;
begin
  Result := CubxIsProcessDpiAware;
  if Result then
    Exit;
  Fn := TSetProcessDpiAwarenessContextFunc(
    LoadUser32Proc('SetProcessDpiAwarenessContext'));
  if Assigned(Fn) then
  begin
    if PerMonitorV2 then
      Result := Fn(CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2)
    else
      Result := Fn(CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE);
  end;
  { Older systems: fall back to the classic opt-in. }
  if not Result then
    Result := SetProcessDPIAware;
end;

function CubxIsProcessDpiAware: Boolean;
const
  { PROCESS_PER_MONITOR_DPI_AWARE (shcore.h) }
  PROCESS_PER_MONITOR_DPI_AWARE = 2;
var
  Lib: HMODULE;
  Fn: TGetProcessDpiAwarenessFunc;
  IsAware: TIsProcessDPIAwareFunc;
  Awareness: Integer;
begin
  Result := False;
  { Windows 8.1+: shcore!GetProcessDpiAwareness reports the real process
    DPI awareness (0 unaware, 1 system aware, 2 per-monitor aware). }
  Lib := LoadLibrary('shcore.dll');
  if Lib <> 0 then
  try
    Fn := TGetProcessDpiAwarenessFunc(GetProcAddress(Lib,
      'GetProcessDpiAwareness'));
    if Assigned(Fn) then
    begin
      Awareness := 0;
      if Fn(GetCurrentProcess, Awareness) >= 0 then
        Exit(Awareness >= PROCESS_PER_MONITOR_DPI_AWARE);
    end;
  finally
    FreeLibrary(Lib);
  end;
  { Older Windows: only the classic system-aware opt-in exists, so
    report its state (the best awareness available on that system). }
  IsAware := TIsProcessDPIAwareFunc(LoadUser32Proc('IsProcessDPIAware'));
  if Assigned(IsAware) then
    Result := IsAware();
end;

function CubxGetMonitorDPI(AWindow: HWND): Integer;
var
  Fn: TGetDpiForWindowFunc;
  Dc: HDC;
begin
  Result := 0;
  if AWindow <> 0 then
  begin
    Fn := TGetDpiForWindowFunc(LoadUser32Proc('GetDpiForWindow'));
    if Assigned(Fn) then
      Result := Fn(AWindow)
    else
    begin
      { Fallback: device caps of the window's screen. }
      Dc := GetDC(0);
      try
        Result := GetDeviceCaps(Dc, LOGPIXELSY);
      finally
        ReleaseDC(0, Dc);
      end;
    end;
  end;
  if Result = 0 then
    Result := CUBX_BASE_DPI;
end;

function CubxGetScreenDPI: Integer;
var
  Dc: HDC;
begin
  Dc := GetDC(0);
  try
    Result := GetDeviceCaps(Dc, LOGPIXELSY);
  finally
    ReleaseDC(0, Dc);
  end;
  if Result = 0 then
    Result := CUBX_BASE_DPI;
end;

function CubxScaleDPI(Value: Integer; FromDpi, ToDpi: Integer): Integer;
begin
  if (FromDpi <= 0) or (ToDpi <= 0) then
    Result := Value
  else if Value = 0 then
    Result := 0
  else
    Result := MulDiv(Value, ToDpi, FromDpi);
end;

function CubxScaleDPIForWindow(Value: Integer; AWindow: HWND): Integer;
begin
  Result := CubxScaleDPI(Value, CUBX_BASE_DPI, CubxGetMonitorDPI(AWindow));
end;

function CubxGetControlDPI(AControl: TControl): Integer;
var
  WinCtrl: TWinControl;
begin
  if (AControl <> nil) and (AControl is TWinControl) then
  begin
    WinCtrl := TWinControl(AControl);
    { NOTE: test HandleAllocated first (a plain FHandle<>0 test that never
      forces creation). Reading Handle directly on a handle-less control
      forces handle creation (LCL eager-handle semantics), which raises
      when the parent chain has no window yet; the fallback below matches
      the documented behavior. }
    if WinCtrl.HandleAllocated then
      Exit(CubxGetMonitorDPI(WinCtrl.Handle));
  end;
  Result := CubxGetScreenDPI;
end;

procedure CubxScaleSize(var AWidth, AHeight: Integer; FromDpi, ToDpi: Integer);
begin
  AWidth := CubxScaleDPI(AWidth, FromDpi, ToDpi);
  AHeight := CubxScaleDPI(AHeight, FromDpi, ToDpi);
end;

procedure CubxApplyDpiToControl(AControl: TControl; OldDpi, NewDpi: Integer);
var
  OldFont: TFont;
  Scale: Single;
begin
  if (AControl = nil) or (OldDpi = NewDpi) or (OldDpi <= 0) or (NewDpi <= 0) then
    Exit;
  Scale := NewDpi / OldDpi;

  OldFont := TFont.Create;
  try
    OldFont.Assign(AControl.Font);
    if OldFont.Size > 0 then
    begin
      AControl.Font.Size := Round(OldFont.Size * Scale);
      if AControl.Font.Size < 1 then
        AControl.Font.Size := 1;
    end;
    if OldFont.Height > 0 then
    begin
      AControl.Font.Height := Round(OldFont.Height * Scale);
      if AControl.Font.Height < 1 then
        AControl.Font.Height := 1;
    end;
  finally
    OldFont.Free;
  end;

  { Geometry: scale position and size relative to the parent. }
  AControl.SetBounds(
    Round(AControl.Left * Scale),
    Round(AControl.Top * Scale),
    Round(AControl.Width * Scale),
    Round(AControl.Height * Scale));

  AControl.Invalidate;
end;

end.