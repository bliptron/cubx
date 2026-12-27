# Limitations and Platform Notes

This page collects the known gaps, intentional API reductions and platform constraints of the current Cubx snapshot. For the complete identifier-by-identifier record see [`naming-map.md`](naming-map.md).

## Platform

- **Target:** Lazarus 4.8 / FPC 3.2.2, Windows `x86_64-win64`, win32 widgetset. Builds target LCL only.
- **No VCL/Delphi support:** there are no VCL branches or includes. The library is intentionally LCL-only.
- **Threading:** treat all controls and items as main-GUI-thread objects.
- **DPR/manifest:** call `CubxSetProcessDpiAwareness` early in the program startup for per-monitor v2 awareness (see [HighDPI guide](guides/high-dpi.md)).

## Known functional gaps

- **DPI awareness query:** `CubxIsProcessDpiAware` now queries the process awareness dynamically (`GetProcessDpiAwareness` from `shcore.dll`, falling back to `IsProcessDPIAware` on older Windows). On Windows 8.1+ it reports whether the process is per-monitor aware.
- **Form popup animation:** animation degrades to immediate; an optional global hook `CubxAnimateWindowProc` can be assigned by the application to supply a backend.
- **Print support:** print routines were not ported.
- **DWM / NC glass surface:** no DWM non-client toggle; NC is painted manually.
- **VCL styles / Delphi-style skin backend:** dropped. `TCubxSkinType.sknDelphiStyle` remains in the enum for API-shape parity only; no code path returns it. `GetSkinsAndDelphiStyles` returns the registered LCL skins only.
- **Glass painting:** not ported (`IsGlassPainting` removed; always-false paths removed).
- **System-menu glue / accessibility:** accessibility (MSAA) is not implemented; some reference internal helpers are omitted.

## Intentionally dropped or reshaped reference API

These are documented in detail in `docs/naming-map.md` under "Dropped / reshaped surface":

- **Members missing on mapped classes:**
  - `ImageName` on the item/label/button/speed-button/edit-item classes — LCL image lists have no named-image API; use `ImageIndex`/`Images`.
  - `Padding` on `TCubxPanel` and `TCubxGroupBox`.
  - `AutoDropDownWidth` on `TCubxComboBox` and `TCubxFontComboBox` — use `CubxCalcMaxDropDownWidth` where applicable.
  - `Ctl3D`, `ParentCtl3D` on `TCubxPageScroller`.
  - `StyleName`, `IsItemHeightStored`, and published `OnCanResize` (the event type `TCubxCanResizeEvent` is retained for compatibility, and `OnMoving` is available on panels).
  - `FormCreate` on the rebuilt forms and form-internal handler names on `TCubxColorPickerForm`.
- **Enums dropped/reshaped:**
  - `TTBAnimationDirection` — dropped; the LCL-only port ships no animation helper (form popups display immediately unless the application assigns `CubxAnimateWindowProc`).
  - `TSpBorderIcon` — use LCL `TBorderIcon`/`BorderIcons`.
  - `TSpTBXSkinPartsType` — replaced by `TCubxSkinOptionCategory` fields `Body`, `Borders`, `TextColor`.
- **Design-time scope:** the design package registers 33 palette components, 3 tab container classes, 13 item classes and the `TImageIndex` property editor (`TCubxImageIndexEditor`). The legacy items editor, component editors, image-name property editor and demand-load switch are not ported.

## Public identifiers that are not reference API

`docs/naming-map.md` lists the port-only public surface (new helper units, constants, overloads and helper classes). These are deliberately supported port additions; the previously unreferenced constants/helpers were removed during cleanup.

## Documentation and source-comment status

- Source files still contain historical implementation notes and references to internal design decisions; treat this documentation, `docs/api/`, and `docs/naming-map.md` as the supported integration references.

## Versioning / license

- License: see `LICENSE.txt` at the repository root (MIT License).
- No formal semantic-version policy is defined yet; public declarations in `source/*.pas` are the authoritative API. Remaining non-blocking follow-up items are tracked in [roadmap.md](roadmap.md).
