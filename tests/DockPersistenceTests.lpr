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

{ DockPersistenceTests - runtime validation of the dock position
  persistence surface (CubxDock.pas): the INI round-trip
  (CubxIniSavePositions / CubxIniLoadPositions over a temp file), the
  registry round-trip (CubxRegSavePositions / CubxRegLoadPositions over
  an HKCU test key, removed by the cleanup below), the floating-state
  persistence (the '+' dock marker + the last-dock memory), the
  undocked-window skip and the unnamed-dock save error path.

  Same harness pattern as the tests/ probes: a real form is shown
  briefly, the checks run synchronously and PASS/FAIL lines are logged
  to stdout and DockPersistenceTests.log next to the exe. Exit code:
  0 = all checks passed, 1 = failures/exception. It terminates by
  itself. }

program DockPersistenceTests;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Classes, Controls, SysUtils, IniFiles, Windows,
  CubxDpi, CubxDock, CubxDockPanels;

const
  { Test registry location under HKCU; the cleanup removes it. }
  CUBX_TEST_REG_BASE = 'Software\CubxTests';
  CUBX_TEST_REG_KEY = CUBX_TEST_REG_BASE + '\DockPersistence';
  CUBX_TEST_WINDOW_NAME = 'PersistPanel';
  CUBX_TEST_LOOSE_NAME = 'LoosePanel';
  CUBX_TEST_INI_PREFIX = 'Persist_';

var
  Log: TStringList;
  FailCount: Integer = 0;

procedure LogLine(const S: String);
begin
  Log.Add(S);
  Writeln(S);
  { Save incrementally so a crash/hang still leaves the progress on disk }
  Log.SaveToFile(IncludeTrailingPathDelimiter(
    ExtractFilePath(ParamStr(0))) + 'DockPersistenceTests.log');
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

{ --- raw registry helpers (the engine writes the values with the Win32
    registry API; the verification reads them back the same way) --- }

function CubxTestRegOpenWindow(const WindowName: String;
  var Key: HKEY): Boolean;
begin
  Result := RegOpenKeyEx(HKEY_CURRENT_USER,
    PChar(CUBX_TEST_REG_KEY + '\' + WindowName), 0,
    KEY_QUERY_VALUE, Key) = ERROR_SUCCESS;
end;

function CubxTestRegReadInt(const WindowName, ValueName: String;
  out Value: Longint): Boolean;
var
  Key: HKEY;
  Typ: DWORD;
  Data: DWORD;
  DataSize: DWORD;
begin
  Result := False;
  Value := 0;
  if not CubxTestRegOpenWindow(WindowName, Key) then
    Exit;
  try
    DataSize := SizeOf(Data);
    if RegQueryValueEx(Key, PChar(ValueName), nil, @Typ, @Data,
      @DataSize) = ERROR_SUCCESS then
      if Typ = REG_DWORD then
      begin
        Value := Longint(Data);
        Result := True;
      end;
  finally
    RegCloseKey(Key);
  end;
end;

function CubxTestRegReadString(const WindowName, ValueName: String;
  out Value: String): Boolean;
var
  Key: HKEY;
  Typ: DWORD;
  Buf: array[0..2047] of Char;
  DataSize: DWORD;
begin
  Result := False;
  Value := '';
  if not CubxTestRegOpenWindow(WindowName, Key) then
    Exit;
  try
    DataSize := SizeOf(Buf) - 1;
    if RegQueryValueEx(Key, PChar(ValueName), nil, @Typ, @Buf,
      @DataSize) = ERROR_SUCCESS then
      if Typ = REG_SZ then
      begin
        Value := StrPas(Buf);
        Result := True;
      end;
  finally
    RegCloseKey(Key);
  end;
end;

function CubxTestRegKeyExists(const WindowName: String): Boolean;
var
  Key: HKEY;
begin
  Result := CubxTestRegOpenWindow(WindowName, Key);
  if Result then
    RegCloseKey(Key);
end;

{ The test writes exactly one window subkey under the base key (the
  window names are fixed), so the cleanup deletes the known keys; the
  shared parent is removed best-effort. }
procedure CubxTestCleanupReg;
var
  Res: LongInt;
begin
  Res := RegDeleteKey(HKEY_CURRENT_USER,
    PChar(CUBX_TEST_REG_KEY + '\' + CUBX_TEST_WINDOW_NAME));
  Check('registry cleanup: the window subkey is removed',
    Res = ERROR_SUCCESS, 'res ' + IntToStr(Res));
  Res := RegDeleteKey(HKEY_CURRENT_USER, PChar(CUBX_TEST_REG_KEY));
  Check('registry cleanup: the base key is removed',
    Res = ERROR_SUCCESS, 'res ' + IntToStr(Res));
  Res := RegDeleteKey(HKEY_CURRENT_USER, PChar(CUBX_TEST_REG_BASE));
  LogLine('diag: shared parent removal res ' + IntToStr(Res));
end;

procedure RunTests;
var
  Frm: TCustomForm;
  MD: TCubxMultiDock;
  MD2: TCubxMultiDock;
  P1: TCubxDockablePanel;
  P2: TCubxDockablePanel;
  P3: TCubxDockablePanel;
  IniPath: String;
  Ini: TIniFile;
  SavedDockPos, SavedDockRow: Integer;
  S: String;
  I: Longint;
  OK: Boolean;
  RegSaved: Boolean;
  Msg: String;

  procedure Pump(N: Integer);
  var
    K: Integer;
  begin
    for K := 1 to N do
      Application.ProcessMessages;
  end;

begin
  RegSaved := False;
  LogLine('diag: screen DPI ' + IntToStr(CubxGetScreenDPI));

  Frm := TCustomForm.CreateNew(nil);
  try
    Frm.Caption := 'DockPersistenceTests';
    Frm.Position := poScreenCenter;
    Frm.Width := 640;
    Frm.Height := 480;

    LogLine('--- setup ---');

    MD := TCubxMultiDock.Create(Frm);
    MD.Name := 'Dock1';
    MD.Parent := Frm;
    MD.Align := alLeft;
    MD.Width := 200;

    P1 := TCubxDockablePanel.Create(Frm);
    P1.Name := CUBX_TEST_WINDOW_NAME;
    P1.Caption := 'Persist';
    P1.Parent := MD;

    P2 := TCubxDockablePanel.Create(Frm);
    P2.Name := CUBX_TEST_LOOSE_NAME;
    P2.Caption := 'Loose';
    { P2 stays undocked and unfloated: the save skips it. }

    Frm.Show;
    Pump(3);
    MD.ArrangeToolbars;
    Pump(3);
    MD.UpdateDockablePanelsDockPos;
    Pump(3);

    Check('P1 docked on the MultiDock', P1.Docked and (P1.CurrentDock = MD),
      'docked=' + BoolToStr(P1.Docked, True));
    SavedDockPos := P1.DockPos;
    SavedDockRow := P1.DockRow;
    LogLine('diag: saved DockRow=' + IntToStr(SavedDockRow) +
      ' DockPos=' + IntToStr(SavedDockPos));

    LogLine('--- INI save ---');

    IniPath := IncludeTrailingPathDelimiter(
      ExtractFilePath(ParamStr(0))) + 'DockPersistenceTests.ini';
    SysUtils.DeleteFile(IniPath);
    CubxIniSavePositions(Frm, IniPath, CUBX_TEST_INI_PREFIX);
    Check('ini file written', FileExists(IniPath));

    if FileExists(IniPath) then
    begin
      Ini := TIniFile.Create(IniPath);
      try
        Check('ini: Rev = the current revision',
          Ini.ReadInteger(CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME,
            'Rev', -1) = 2000,
          'got ' + IntToStr(Ini.ReadInteger(
            CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME, 'Rev', -1)));
        Check('ini: DockedTo = the dock name',
          Ini.ReadString(CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME,
            'DockedTo', '') = 'Dock1',
          'got ''' + Ini.ReadString(
            CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME,
            'DockedTo', '') + '''');
        Check('ini: Visible saved',
          Ini.ReadInteger(CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME,
            'Visible', -1) = 1,
          'got ' + IntToStr(Ini.ReadInteger(
            CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME, 'Visible', -1)));
        Check('ini: the loose panel is skipped',
          not Ini.ValueExists(CUBX_TEST_INI_PREFIX + CUBX_TEST_LOOSE_NAME,
            'Rev'));
      finally
        Ini.Free;
      end;
    end;

    LogLine('--- INI round-trip ---');

    P1.Floating := True;
    Pump(3);
    Check('P1 floats after the state change', P1.Floating,
      'floating=' + BoolToStr(P1.Floating, True));
    CubxIniLoadPositions(Frm, IniPath, CUBX_TEST_INI_PREFIX);
    Pump(3);
    Check('ini load re-docks P1', P1.Docked and (P1.CurrentDock = MD),
      'docked=' + BoolToStr(P1.Docked, True));
    Check('ini load restores DockPos', P1.DockPos = SavedDockPos,
      'got ' + IntToStr(P1.DockPos) + ' expect ' +
      IntToStr(SavedDockPos));
    Check('ini load restores DockRow', P1.DockRow = SavedDockRow,
      'got ' + IntToStr(P1.DockRow) + ' expect ' +
      IntToStr(SavedDockRow));
    Check('P1 visible after load', P1.Visible);

    LogLine('--- floating persistence ---');

    P1.Floating := True;
    Pump(3);
    CubxIniSavePositions(Frm, IniPath, CUBX_TEST_INI_PREFIX);
    Ini := TIniFile.Create(IniPath);
    try
      Check('floating saves the + dock marker',
        Ini.ReadString(CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME,
          'DockedTo', '') = '+',
        'got ''' + Ini.ReadString(
          CUBX_TEST_INI_PREFIX + CUBX_TEST_WINDOW_NAME,
          'DockedTo', '') + '''');
    finally
      Ini.Free;
    end;

    { Load the floating state back: the '+' marker floats the window
      and the last-dock memory restores the dock link. }
    CubxIniLoadPositions(Frm, IniPath, CUBX_TEST_INI_PREFIX);
    Pump(3);
    Check('ini load restores the floating state', P1.Floating,
      'floating=' + BoolToStr(P1.Floating, True));
    Check('floating load remembers the last dock', P1.LastDock = MD,
      'last dock=' + P1.LastDock.ClassName);

    { Back to docked for the registry phase. }
    P1.Floating := False;
    Pump(3);
    if not P1.Docked then
    begin
      P1.Parent := MD;
      Pump(3);
    end;
    Check('P1 docked again for the registry phase',
      P1.Docked and (P1.CurrentDock = MD),
      'docked=' + BoolToStr(P1.Docked, True));

    LogLine('--- registry save ---');

    CubxRegSavePositions(Frm, HKEY_CURRENT_USER, CUBX_TEST_REG_KEY);
    RegSaved := True;
    OK := CubxTestRegReadInt(CUBX_TEST_WINDOW_NAME, 'Rev', I);
    Check('reg: Rev = the current revision', OK and (I = 2000),
      'read=' + BoolToStr(OK, True) + ' got ' + IntToStr(I));
    OK := CubxTestRegReadString(CUBX_TEST_WINDOW_NAME, 'DockedTo', S);
    Check('reg: DockedTo = the dock name', OK and (S = 'Dock1'),
      'read=' + BoolToStr(OK, True) + ' got ''' + S + '''');
    Check('reg: the loose panel key is absent',
      not CubxTestRegKeyExists(CUBX_TEST_LOOSE_NAME));

    LogLine('--- registry round-trip ---');

    P1.Floating := True;
    Pump(3);
    CubxRegLoadPositions(Frm, HKEY_CURRENT_USER, CUBX_TEST_REG_KEY);
    Pump(3);
    Check('reg load re-docks P1', P1.Docked and (P1.CurrentDock = MD),
      'docked=' + BoolToStr(P1.Docked, True));
    Check('reg load restores DockPos', P1.DockPos = SavedDockPos,
      'got ' + IntToStr(P1.DockPos) + ' expect ' +
      IntToStr(SavedDockPos));

    LogLine('--- unnamed dock save raises ---');

    MD2 := TCubxMultiDock.Create(Frm);
    MD2.Parent := Frm;
    MD2.Align := alRight;
    MD2.Width := 120;
    Pump(3);
    P3 := TCubxDockablePanel.Create(Frm);
    P3.Name := 'UnnamedDockPanel';
    P3.Caption := 'Unnamed';
    P3.Parent := MD2;
    Pump(3);
    Check('P3 docked on the unnamed dock',
      P3.Docked and (P3.CurrentDock = MD2),
      'docked=' + BoolToStr(P3.Docked, True));
    Msg := '';
    try
      CubxIniSavePositions(Frm, IniPath, CUBX_TEST_INI_PREFIX);
    except
      on E: ECubxDockError do
        Msg := E.Message;
      on E: Exception do
        Msg := E.ClassName + ': ' + E.Message;
    end;
    Check('save raises for a dock without a Name', Msg <> '',
      'no exception raised');
    Check('the raise message mentions the Name property',
      Pos('Name', Msg) > 0, 'msg: ' + Msg);

    LogLine('--- summary ---');
    if RegSaved then
      CubxTestCleanupReg;
    if FailCount = 0 then
      LogLine('ALL CHECKS PASSED')
    else
      LogLine(IntToStr(FailCount) + ' CHECK(S) FAILED');

    Log.SaveToFile(IncludeTrailingPathDelimiter(
      ExtractFilePath(ParamStr(0))) + 'DockPersistenceTests.log');
  finally
    Frm.Free;
  end;
end;

begin
  Log := TStringList.Create;
  try
    LogLine('DockPersistenceTests ' + FormatDateTime('yyyy-mm-dd hh:nn:ss',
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
