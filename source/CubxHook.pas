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

unit CubxHook;

{$mode objfpc}{$H+}

interface

uses
  Windows;

type
  { Codes delivered to registered hook procedures. hpSendActivate and
    hpSendActivateApp correspond to WM_ACTIVATE and WM_ACTIVATEAPP,
    hpSendWindowPosChanged to WM_WINDOWPOSCHANGED, hpPreDestroy to the
    pre-destroy window notification, and hpGetMessage to the raw message
    stream. }
  TCubxHookProcCode = (hpSendActivate, hpSendActivateApp,
    hpSendWindowPosChanged, hpPreDestroy, hpGetMessage);
  TCubxHookProcCodes = set of TCubxHookProcCode;

  { Hook procedure type. }
  TCubxHookProc = procedure(Code: TCubxHookProcCode; Wnd: HWND;
    WParam: WPARAM; LParam: LPARAM);

{ Registers AProc to receive the hook events listed in ACodes on behalf of
  AUser. The underlying Windows hooks are installed once per hook type and
  legacy design counted; they are removed when the last registered user for
  that hook type unregisters. }
procedure CubxInstallHookProc(AUser: TObject; AProc: TCubxHookProc;
  ACodes: TCubxHookProcCodes);

{ Unregisters AProc for AUser. }
procedure CubxUninstallHookProc(AUser: TObject; AProc: TCubxHookProc);

implementation

uses
  SysUtils, Classes;

type
  TCubxHookType = (htCallWndProc, htCBT, htGetMessage);
  TCubxHookTypes = set of TCubxHookType;

  TCubxHookUserData = class
    Prev: TCubxHookUserData;
    User: TObject;
    InstalledHookTypes: TCubxHookTypes;
  end;

  TCubxHookProcData = class
    Proc: TCubxHookProc;
    Codes: TCubxHookProcCodes;
    LastUserData: TCubxHookUserData;
  end;

  TCubxHookInfo = class
    Handles: array[TCubxHookType] of HHOOK;
    Counts: array[TCubxHookType] of Longint;
  end;

  { The Windows unit on this platform does not declare the CWP struct used
    by the WH_CALLWNDPROC hook. The message field is named "msg" because
    "message" is a compiler directive keyword. Note that fields of this
    pointer must be accessed with an explicit dereference (CWPStruct^.msg);
    FPC does not support Delphi's implicit pointer field dereference. }
  TCubxCWPStruct = record
    hwnd: HWND;
    msg: UINT;
    wParam: WPARAM;
    lParam: LPARAM;
    time: DWORD;
    pt: TPoint;
  end;
  PCubxCWPStruct = ^TCubxCWPStruct;

threadvar
  HookInfo: TCubxHookInfo;
  HookProcList: TList;


function CubxCallWndProcHook(Code: Integer; WParam: WPARAM;
  LParam: LPARAM): LRESULT; stdcall;
type
  TCubxHookProcCodeMsgs = hpSendActivate..hpSendWindowPosChanged;
const
  MsgMap: array[TCubxHookProcCodeMsgs] of UINT =
    (WM_ACTIVATE, WM_ACTIVATEAPP, WM_WINDOWPOSCHANGED);
var
  J: TCubxHookProcCodeMsgs;
  I: Integer;
  CWPStruct: PCubxCWPStruct;
begin
  if (HookProcList <> nil) and (Code = HC_ACTION) then
  begin
    CWPStruct := PCubxCWPStruct(LParam);
    for J := Low(J) to High(J) do
      if CWPStruct^.msg = MsgMap[J] then
      begin
        for I := 0 to HookProcList.Count - 1 do
          try
            with TCubxHookProcData(HookProcList[I]) do
              if J in Codes then
                Proc(J, CWPStruct^.hwnd, CWPStruct^.WParam, CWPStruct^.LParam);
          except
          end;
        Break;
      end;
  end;
  Result := CallNextHookEx(HookInfo.Handles[htCallWndProc], Code,
    WParam, LParam);
end;

function CubxCBTHook(Code: Integer; WParam: WPARAM;
  LParam: LPARAM): LRESULT; stdcall;
var
  I: Integer;
begin
  if (HookProcList <> nil) and (Code = HCBT_DESTROYWND) then
    for I := 0 to HookProcList.Count - 1 do
      try
        with TCubxHookProcData(HookProcList[I]) do
          if hpPreDestroy in Codes then
            Proc(hpPreDestroy, HWND(WParam), 0, 0);
      except
      end;
  Result := CallNextHookEx(HookInfo.Handles[htCBT], Code, WParam, LParam);
end;

function CubxGetMessageHook(Code: Integer; WParam: WPARAM;
  LParam: LPARAM): LRESULT; stdcall;
var
  I: Integer;
begin
  if (HookProcList <> nil) and (Code = HC_ACTION) then
    for I := 0 to HookProcList.Count - 1 do
      try
        with TCubxHookProcData(HookProcList[I]) do
          if hpGetMessage in Codes then
            Proc(hpGetMessage, 0, WParam, LParam);
      except
      end;
  Result := CallNextHookEx(HookInfo.Handles[htGetMessage], Code,
    WParam, LParam);
end;

function CubxHookCodesToTypes(Codes: TCubxHookProcCodes): TCubxHookTypes;
const
  HookCodeToType: array[TCubxHookProcCode] of TCubxHookType =
    (htCallWndProc, htCallWndProc, htCallWndProc, htCBT, htGetMessage);
var
  J: TCubxHookProcCode;
begin
  Result := [];
  for J := Low(J) to High(J) do
    if J in Codes then
      Include(Result, HookCodeToType[J]);
end;

var
  HookProcs: array[TCubxHookType] of TFNHookProc;
const
  HookIDs: array[TCubxHookType] of Integer =
    (WH_CALLWNDPROC, WH_CBT, WH_GETMESSAGE);

procedure CubxInstallHooks(ATypes: TCubxHookTypes;
  var InstalledTypes: TCubxHookTypes);
var
  T: TCubxHookType;
begin
  if HookInfo = nil then
    HookInfo := TCubxHookInfo.Create;

  { Don't increment legacy design counts for hook types that were already
    installed previously }
  ATypes := ATypes - InstalledTypes;

  { Increment legacy design counts first. This should never raise an exception. }
  for T := Low(T) to High(T) do
    if T in ATypes then
    begin
      Inc(HookInfo.Counts[T]);
      Include(InstalledTypes, T);
    end;

  { Then install the hooks }
  for T := Low(T) to High(T) do
    if T in InstalledTypes then
      if HookInfo.Handles[T] = 0 then
        { SetWindowsHookEx maps to the wide-character API on this platform,
          so no platform branch is needed here. (The legacy design only used
          the wide API on Windows NT; Win64 is always NT.) }
        HookInfo.Handles[T] := SetWindowsHookEx(HookIDs[T], HookProcs[T],
          0, GetCurrentThreadId);
end;

procedure CubxUninstallHooks(const ATypes: TCubxHookTypes;
  const Force: Boolean);
var
  T: TCubxHookType;
begin
  { HookInfo can be nil if CubxInstallHooks was never called previously
    (e.g. when we're being called with Force=True), or if it was called
    but failed with an exception }
  if HookInfo = nil then
    Exit;

  { Decrement legacy design counts first. This should never raise an exception. }
  if not Force then
    for T := Low(T) to High(T) do
      if T in ATypes then
        Dec(HookInfo.Counts[T]);

  { Then uninstall the hooks }
  for T := Low(T) to High(T) do
    if T in ATypes then
      if (Force or (HookInfo.Counts[T] = 0)) and
        (HookInfo.Handles[T] <> 0) then
      begin
        UnhookWindowsHookEx(HookInfo.Handles[T]);
        HookInfo.Handles[T] := 0;
      end;

  { If all hooks are uninstalled, free HookInfo }
  for T := Low(T) to High(T) do
    if (HookInfo.Counts[T] <> 0) or (HookInfo.Handles[T] <> 0) then
      Exit;
  FreeAndNil(HookInfo);
end;

procedure CubxInstallHookProc(AUser: TObject; AProc: TCubxHookProc;
  ACodes: TCubxHookProcCodes);
var
  Found: Boolean;
  I: Integer;
  UserData: TCubxHookUserData;
  ProcData: TCubxHookProcData;
label AlreadyInstalled;
begin
  if HookProcList = nil then
    HookProcList := TList.Create;
  Found := False;
  UserData := nil;  { avoid warning }
  for I := 0 to HookProcList.Count - 1 do
  begin
    ProcData := TCubxHookProcData(HookProcList[I]);
    if ProcData.Proc = AProc then
    begin
      UserData := ProcData.LastUserData;
      while Assigned(UserData) do
      begin
        if UserData.User = AUser then
        begin
          { CubxInstallHookProc was already called for AUser/AProc. Go ahead
            and call CubxInstallHooks again just in case the hooks weren't
            successfully installed last time. }
          goto AlreadyInstalled;
        end;
        UserData := UserData.Prev;
      end;
      UserData := TCubxHookUserData.Create;
      UserData.Prev := ProcData.LastUserData;
      UserData.User := AUser;
      UserData.InstalledHookTypes := [];
      ProcData.LastUserData := UserData;
      Found := True;
      Break;
    end;
  end;
  if not Found then
  begin
    UserData := TCubxHookUserData.Create;
    try
      UserData.Prev := nil;
      UserData.User := AUser;
      UserData.InstalledHookTypes := [];
      HookProcList.Expand;
      ProcData := TCubxHookProcData.Create;
    except
      UserData.Free;
      raise;
    end;
    ProcData.Proc := AProc;
    ProcData.Codes := ACodes;
    ProcData.LastUserData := UserData;
    HookProcList.Add(ProcData);
  end;
AlreadyInstalled:
  CubxInstallHooks(CubxHookCodesToTypes(ACodes),
    UserData.InstalledHookTypes);
end;

procedure CubxUninstallHookProc(AUser: TObject; AProc: TCubxHookProc);
var
  I: Integer;
  ProcData: TCubxHookProcData;
  NextUserData, UserData: TCubxHookUserData;
  T: TCubxHookTypes;
begin
  if HookProcList = nil then Exit;
  for I := 0 to HookProcList.Count - 1 do
  begin
    ProcData := TCubxHookProcData(HookProcList[I]);
    if ProcData.Proc = AProc then
    begin
      { Locate the UserData record }
      NextUserData := nil;
      UserData := ProcData.LastUserData;
      while Assigned(UserData) and (UserData.User <> AUser) do
      begin
        NextUserData := UserData;
        UserData := UserData.Prev;
      end;
      if UserData = nil then
        Exit;

      { Remove record from linked list }
      if NextUserData = nil then
      begin
        { It's the last item in the list }
        if UserData.Prev = nil then
        begin
          { It's the only item in the list, so destroy the ProcData record }
          HookProcList.Delete(I);
          ProcData.Free;
        end
        else
          ProcData.LastUserData := UserData.Prev;
      end
      else
        NextUserData.Prev := UserData.Prev;

      T := UserData.InstalledHookTypes;
      UserData.Free;
      CubxUninstallHooks(T, False);
      Break;
    end;
  end;
  if HookProcList.Count = 0 then
    FreeAndNil(HookProcList);
end;

initialization
  { Hook procedures are assigned here rather than in a const array; either
    works, but runtime initialization keeps the structure identical to the
    legacy design implementation. }
  HookProcs[htCallWndProc] := @CubxCallWndProcHook;
  HookProcs[htCBT] := @CubxCBTHook;
  HookProcs[htGetMessage] := @CubxGetMessageHook;
finalization
  CubxUninstallHooks([Low(TCubxHookType)..High(TCubxHookType)], True);
end.
