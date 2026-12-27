# HighDPI and Scaling

Cubx centralizes DPI math in `CubxDpi.pas`. The target is a Windows win32 LCL application with per-monitor v2 awareness opted in programmatically.

## Process awareness

Call early in program startup, before creating any window:

```pascal
uses CubxDpi;

begin
  CubxSetProcessDpiAwareness(True); // PerMonitorV2; falls back to classic opt-in
  Application.Initialize;
  ...
end;
```

- `CubxSetProcessDpiAwareness(PerMonitorV2: Boolean = True): Boolean` — returns `True` when awareness was set or already active.
- `CubxIsProcessDpiAware: Boolean` — returns `True` when the process is per-monitor DPI aware. It loads `GetProcessDpiAwareness` from `shcore.dll` (Windows 8.1+) and reports awareness >= per-monitor; on older Windows it falls back to `IsProcessDPIAware`. `CubxSetProcessDpiAwareness` calls this first and returns immediately when already per-monitor aware.

## DPI queries

- `CubxGetScreenDPI: Integer` — primary screen DPI (falls back to `CUBX_BASE_DPI = 96`).
- `CubxGetMonitorDPI(AWindow: HWND): Integer` — DPI of the monitor for a window handle; uses `GetDpiForWindow` when available, otherwise the screen device caps; returns 96 if no handle/info.
- `CubxGetControlDPI(AControl: TControl): Integer` — DPI currently in effect for a control: the monitor DPI when the control is a `TWinControl` with an allocated handle, otherwise the primary screen DPI. It checks `HandleAllocated` first, so it does not force handle creation.

## Scaling helpers

```pascal
function CubxScaleDPI(Value: Integer; FromDpi, ToDpi: Integer): Integer;
function CubxScaleDPIForWindow(Value: Integer; AWindow: HWND): Integer;
procedure CubxScaleSize(var AWidth, AHeight: Integer;
  FromDpi, ToDpi: Integer);
```

- `CubxScaleDPI` scales `Value` from `FromDpi` to `ToDpi` using `MulDiv`; returns `Value` unchanged if either DPI is `<= 0`, and `0` for `Value = 0`.
- `CubxScaleDPIForWindow` scales an unscaled (96-DPI) value to the monitor DPI of `AWindow` (`CubxScaleDPI(Value, CUBX_BASE_DPI, CubxGetMonitorDPI(AWindow))`).
- `CubxScaleSize` scales a width/height pair in place.

Use these in custom paint/layout code instead of hard-coded pixel values:

```pascal
Px := CubxScaleDPIForWindow(8, Handle);
WidthPx := CubxScaleDPI(20, CUBX_BASE_DPI, CubxGetControlDPI(Self));
```

## Control rescaling across monitor moves

`CubxApplyDpiToControl(AControl: TControl; OldDpi, NewDpi: Integer)` rescales a control when it moves between monitors with different DPI:

- exits immediately if `AControl = nil`, `OldDpi = NewDpi`, or either DPI is `<= 0`;
- scales the font size/height (clamping at 1) when defined (`OldFont.Size > 0` / `OldFont.Height > 0`);
- scales `Left`, `Top`, `Width`, `Height` relative to the parent;
- invalidates the control.

Call it from your own `WM_DPICHANGED`/monitor-change handling when you manage a control's layout explicitly:

```pascal
CubxApplyDpiToControl(Panel, OldDpi, NewDpi);
```

`TCubxDpiRescaleEvent` is the callback type for DPI transition handlers (`procedure(Sender: TObject; OldDpi, NewDpi: Integer) of object`); assign it to your own handler method when you need to track rescale events.

## Notes for component authors

- Custom-drawn controls should re-measure using `CubxGetControlDPI(Self)` and `CubxScaleDPI`/`CubxScaleDPIForWindow` rather than relying on fixed pixel constants.
- Cubx internals already call these helpers for most dock/toolbar/item paint code; when embedding Cubx controls in a form that LCL scales itself, verify the interaction between LCL scaling and any explicit `CubxApplyDpiToControl` calls to avoid double scaling.
- LCL's own font/scaling behavior remains active; Cubx does not disable it.
