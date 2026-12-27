# CubxHook

Low-level Windows hook helpers used by the dock engine.

**Source:** `source/CubxHook.pas`  
**Uses (interface):** Windows

**Public types/classes declared:** `TCubxHookProcCode`, `TCubxHookProcCodes`, `TCubxHookProc`

**Unit routines:** `CubxInstallHookProc`, `CubxUninstallHookProc`

## Interface declarations

```pascal
uses
  Windows;

type

  TCubxHookProcCode = (hpSendActivate, hpSendActivateApp,
    hpSendWindowPosChanged, hpPreDestroy, hpGetMessage);
  TCubxHookProcCodes = set of TCubxHookProcCode;

  TCubxHookProc = procedure(Code: TCubxHookProcCode; Wnd: HWND;
    WParam: WPARAM; LParam: LPARAM);

procedure CubxInstallHookProc(AUser: TObject; AProc: TCubxHookProc;
  ACodes: TCubxHookProcCodes);

procedure CubxUninstallHookProc(AUser: TObject; AProc: TCubxHookProc);
```
