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

{ SmokeTests - headless instantiation smoke of the registered class
  family: every class the design-time registration list carries is
  created on a form owner, its identity round-trips (Name / ClassName /
  Owner) and it is released with the owner. A per-class try/except
  keeps one failure from masking the rest.

  NOTE: the class list mirrors the CubxReg registration list; the test
  itself stays runtime-only (it does not depend on the design package).

  Same harness pattern as the tests/ probes: PASS/FAIL lines are logged
  to stdout and SmokeTests.log next to the exe. Exit code:
  0 = all checks passed, 1 = failures/exception. It terminates by
  itself. }

program SmokeTests;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Classes, Controls, SysUtils,
  CubxDock, CubxToolWindow, CubxDockPanels, CubxToolbar, CubxTabs,
  CubxItem, CubxSkinItems, CubxControls, CubxEditors, CubxExtItems,
  CubxExtEditors, CubxMDIMRU, CubxPageScroller, CubxCustomizer,
  CubxFormPopupMenu;

const
  { The registration list carries 33 component classes + 3 tab-container
    classes + 13 item classes. }
  CUBX_EXPECTED_COUNT = 49;

var
  Log: TStringList;
  FailCount: Integer = 0;

procedure LogLine(const S: String);
begin
  Log.Add(S);
  Writeln(S);
  { Save incrementally so a crash/hang still leaves the progress on disk }
  Log.SaveToFile(IncludeTrailingPathDelimiter(
    ExtractFilePath(ParamStr(0))) + 'SmokeTests.log');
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

{ Creates one class on the owner, round-trips the identity and leaves
  the instance for the owner to release. A construction failure is
  reported per class and does not stop the run. }
procedure CheckCreate(AOwner: TComponent; ACls: TComponentClass);
var
  C: TComponent;
  Expected: String;
begin
  Expected := 'Smoke_' + ACls.ClassName;
  C := nil;
  try
    C := ACls.Create(AOwner);
    C.Name := Expected;
    Check('create ' + ACls.ClassName,
      (C.Name = Expected) and (C.Owner = AOwner) and
      (C.ClassName = ACls.ClassName),
      'name=' + C.Name);
  except
    on E: Exception do
      Check('create ' + ACls.ClassName, False,
        E.ClassName + ': ' + E.Message);
  end;
end;

procedure RunTests;
var
  Owner: TCustomForm;
begin
  Owner := TCustomForm.CreateNew(nil);
  try
    Owner.Caption := 'SmokeTests';

    LogLine('--- component classes (palette registration list) ---');
    CheckCreate(Owner, TCubxDock);
    CheckCreate(Owner, TCubxMultiDock);
    CheckCreate(Owner, TCubxToolbar);
    CheckCreate(Owner, TCubxToolWindow);
    CheckCreate(Owner, TCubxDockablePanel);
    CheckCreate(Owner, TCubxTabSet);
    CheckCreate(Owner, TCubxTabControl);
    CheckCreate(Owner, TCubxSkinStatusBar);
    CheckCreate(Owner, TCubxPopupMenu);
    CheckCreate(Owner, TCubxFormPopupMenu);
    CheckCreate(Owner, TCubxSkinTitleBar);
    CheckCreate(Owner, TCubxLabel);
    CheckCreate(Owner, TCubxCheckBox);
    CheckCreate(Owner, TCubxRadioButton);
    CheckCreate(Owner, TCubxButton);
    CheckCreate(Owner, TCubxSpeedButton);
    CheckCreate(Owner, TCubxProgressBar);
    CheckCreate(Owner, TCubxTrackBar);
    CheckCreate(Owner, TCubxSplitter);
    CheckCreate(Owner, TCubxPanel);
    CheckCreate(Owner, TCubxGroupBox);
    CheckCreate(Owner, TCubxRadioGroup);
    CheckCreate(Owner, TCubxEdit);
    CheckCreate(Owner, TCubxButtonEdit);
    CheckCreate(Owner, TCubxSpinEdit);
    CheckCreate(Owner, TCubxColorEdit);
    CheckCreate(Owner, TCubxComboBox);
    CheckCreate(Owner, TCubxFontComboBox);
    CheckCreate(Owner, TCubxListBox);
    CheckCreate(Owner, TCubxCheckListBox);
    CheckCreate(Owner, TCubxColorListBox);
    CheckCreate(Owner, TCubxPageScroller);
    CheckCreate(Owner, TCubxCustomizer);

    LogLine('--- tab-container classes ---');
    CheckCreate(Owner, TCubxTabSheet);
    CheckCreate(Owner, TCubxCustomTabSet);
    CheckCreate(Owner, TCubxCustomTabControl);

    LogLine('--- item classes ---');
    CheckCreate(Owner, TCubxItem);
    CheckCreate(Owner, TCubxSubmenuItem);
    CheckCreate(Owner, TCubxSeparatorItem);
    CheckCreate(Owner, TCubxSkinRightAlignSpacerItem);
    CheckCreate(Owner, TCubxSkinLabelItem);
    CheckCreate(Owner, TCubxSkinGroupItem);
    CheckCreate(Owner, TCubxSkinColorItem);
    CheckCreate(Owner, TCubxTabItem);
    CheckCreate(Owner, TCubxEditItem);
    CheckCreate(Owner, TCubxSkinSpinEditItem);
    CheckCreate(Owner, TCubxToolPalette);
    CheckCreate(Owner, TCubxSkinColorPalette);
    CheckCreate(Owner, TCubxMRUListItem);

    Check('owner accumulated the instances',
      Owner.ComponentCount = CUBX_EXPECTED_COUNT,
      'got ' + IntToStr(Owner.ComponentCount));

    LogLine('--- summary ---');
    if FailCount = 0 then
      LogLine('ALL CHECKS PASSED')
    else
      LogLine(IntToStr(FailCount) + ' CHECK(S) FAILED');

    Log.SaveToFile(IncludeTrailingPathDelimiter(
      ExtractFilePath(ParamStr(0))) + 'SmokeTests.log');
  finally
    Owner.Free;
  end;
end;

begin
  Log := TStringList.Create;
  try
    LogLine('SmokeTests ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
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
