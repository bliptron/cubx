# CubxDpi

High-DPI helpers: process awareness opt-in, monitor/control DPI queries, scaling math and control rescaling.

**Source:** `source/CubxDpi.pas`  
**Uses (interface):** Windows, Controls, Graphics

**Public types/classes declared:** `TCubxDpiRescaleEvent`

**Unit routines:** `CubxSetProcessDpiAwareness`, `CubxIsProcessDpiAware`, `CubxGetMonitorDPI`, `CubxGetScreenDPI`, `CubxScaleDPI`, `CubxScaleDPIForWindow`, `CubxGetControlDPI`, `CubxApplyDpiToControl`, `CubxScaleSize`

## Interface declarations

```pascal
uses
  Windows, Controls, Graphics;

const

  CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = THandle(-4);
  CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE   = THandle(-3);

  CUBX_BASE_DPI = 96;

type

  TCubxDpiRescaleEvent = procedure(Sender: TObject; OldDpi, NewDpi: Integer)
    of object;

function CubxSetProcessDpiAwareness(PerMonitorV2: Boolean = True): Boolean;

function CubxIsProcessDpiAware: Boolean;

function CubxGetMonitorDPI(AWindow: HWND): Integer;

function CubxGetScreenDPI: Integer;

function CubxScaleDPI(Value: Integer; FromDpi, ToDpi: Integer): Integer;

function CubxScaleDPIForWindow(Value: Integer; AWindow: HWND): Integer;

function CubxGetControlDPI(AControl: TControl): Integer;

procedure CubxApplyDpiToControl(AControl: TControl; OldDpi, NewDpi: Integer);

procedure CubxScaleSize(var AWidth, AHeight: Integer; FromDpi, ToDpi: Integer);
```
