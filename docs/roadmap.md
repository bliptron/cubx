# Roadmap and Follow-up Tasks

Status of work remaining after the review, cleanup and documentation pass. Nothing on this list is blocking the current MIT release; items are tracked for future passes.

## Release / real-world validation

- The five test programs (`SmokeTests`, `DpiScalingTests`, `DockPersistenceTests`, `DockNCProbe`, `DockPanelsProbe`) build with `bash build/build.sh --tests` and pass; re-run them after any change. Exercising the library inside CubicAdventurer remains the next real-world validation step.
- Treat bugs reported from real integration as the next priority and update `docs/`, `docs/naming-map.md` and `AGENTS.md` alongside any API/behaviour fix.

## Accepted legacy gaps (documented, no action required unless needed)

Documented in `docs/naming-map.md` under "Dropped / reshaped surface" and in `docs/limitations.md`:
- `ImageName` on item/control classes (legacy application under migration uses `ImageIndex`).
- `Padding` on panels/group boxes; `AutoDropDownWidth`; `Ctl3D`/`ParentCtl3D`; `StyleName`; `OnCanResize`; form `FormCreate`/DFM-named handlers.
- `TTBAnimationDirection`, `TSpBorderIcon`, `TSpTBXSkinPartsType`.
- Reduced design-time editor surface (no legacy items editor, component editors, image-name editor or demand-load switch).
- MDI handler and accessibility remain deferred.

Add or patch a compatibility shim only if a concrete consumer needs one.

## Optional polish / refactoring

- Consolidate remaining duplicated blocks where behaviour is identical: repeated message-pump loops (`CubxDock`, `CubxPageScroller`), dotted focus-rectangle drawing (`CubxDock`, `CubxToolbar`, `CubxToolWindow`), stock-hint measuring (`CubxControls`, `CubxSkinItems`), parent-form recursion in dock/form handling, default-skin `PaintBackground` duplicate, and the similar rotated-text helpers in `CubxItem`/`CubxSkins` (note: the local `CubxStripAccelChars` variants currently differ in `&&` handling, so consolidate carefully or keep them distinct).
- Route remaining raw `MulDiv(..., 96, ...)` / DPI scaling expressions in individual units through `CubxDpi` helpers (`CubxScaleDPI` / `CubxScaleDPIForWindow`), preserving rounding.
- Optional formatting pass: ~235 source lines exceed 81 bytes (~28 exceed 100), mostly long declarations/comments; wrap only if the 81-byte style is enforced strictly.
- Baseline warnings: 8 compiler warnings remain (2 hidden-method/API-parity warnings in `CubxDock`/`CubxToolbar`, 4 non-portable `Application.Handle` accesses in `CubxDock`, 2 class-type cast warnings in `CubxToolbar`). They are non-fatal; address with targeted directives or small signature/accessor changes only if warning-free builds are wanted.

## Completed in this pass

- MIT license adopted (`LICENSE.txt`, source/demo/test headers, package metadata and docs).
- `src/` renamed to `source/`; package files, docs, API reference and agent files updated.
- `CubxIsProcessDpiAware` implemented with real `GetProcessDpiAwareness` detection and older-Windows fallback.
- Dead public symbols and VCL-only glass/message wiring removed.
- Common helpers consolidated into `CubxCommon` (`CubxGetFormWindowState`/`SetFormWindowState`, monitor/message/list helpers, `CubxCreateMonoBitmap`, `CubxIsWindowsXP`, `CubxCallTrackMouseEvent`, `CubxFindControl`); `CubxPPIScale` delegates to `CubxDpi`.
- Packages cleaned: `../tests` search path removed, `FCL` requirement removed from design package, stale `packagefiles.xml` deleted.
- Documentation set, API reference, `AGENTS.md`, `llms.txt` and updated `docs/naming-map.md` added.
- Editorial source-comment cleanup removed development-process wording; port-only hit-test constants standardized to `CUBX_HT_CUBXDOCK_*`.
- Tests converted to MIT headers; the two dock probes gained `.lpi` projects and are included in `build/build.sh --tests`.
- Build artifacts, generated package units, IDE/package state and test outputs removed; `.gitignore` aligned to the current repository layout.
- CubxShow demo polished: modern six-dot grips, Chrome/Pastel skins, aligned toolbar rows, layout lock, working Tools popup/Customize form and Widgets showcase.
