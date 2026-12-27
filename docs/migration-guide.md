# Legacy Migration Guide (AI-agent and human workflow)

This guide is for migrating an existing Delphi/Lazarus application that uses **TB2K** and/or **SpTBXLib** onto Cubx. The framework itself is LCL-only; this guide and [`naming-map.md`](naming-map.md) are the bridge for the application refactor.

> The authoritative symbol-by-symbol mapping is [`naming-map.md`](naming-map.md). If this guide and the map disagree, the map wins. Do not copy source code from the legacy libraries; use the map and the Cubx API docs only.

## 1. Understand what changes and what does not

Cubx preserves **member names** (properties, methods, events), **enum values** and **Win32 API names** from the reference surface so the application refactor is mainly a **rename of units, types and routines**.

- **Rename:** unit names (`TB2Dock` → `CubxDock`, etc.), type names (`TTBDock` → `TCubxDock`, etc.), unit-level routines (`TBIniLoadPositions` → `CubxIniLoadPositions`, etc.), and mapped constants.
- **Do not rename:** properties, methods, events, published fields, enum values, or Win32 API calls. If a member kept its name, leave the call site unchanged after the owning type is renamed.
- **Dropped/reshaped API:** `docs/naming-map.md` lists every `dropped` / `re-expressed` entry and summarises member/enum gaps under **"Dropped / reshaped surface"**. Those require intentional code changes, not a blind rename.
- **New LCL-only API:** `CubxDpi` and port-only helpers are listed under **"Port-only public API"**. They are not reference renames; use them only where needed.

## 2. Inventory the legacy application

Before editing, collect:

1. All `uses` clauses containing legacy units (e.g. `TB2Dock`, `TB2Item`, `TB2Toolbar`, `TB2ToolWindow`, `TB2ExtItems`, `TB2Hook`, `TB2MRU`, `SpTBXItem`, `SpTBXDkPanels`, `SpTBXControls`, `SpTBXEditors`, `SpTBXExtEditors`, `SpTBXTabs`, `SpTBXSkins`, `SpTBXDefaultSkins`, `SpTBXCustomizer`, `SpTBXCustomizerForm`, `SpTBXPageScroller`, `SpTBXFormPopupMenu`, `SpTBXMDIMRU`, `SpTBXColorPickerForm`, `SpTBXReg`, etc.).
2. All class/type references, routine calls and constants in `.pas`/`.lpr`/`.lfm`/`.dfm`.
3. The application's usage of **dropped features** (see §5): `ImageName`, `Padding`, `AutoDropDownWidth`, `Ctl3D`/`ParentCtl3D`, `StyleName`, `OnCanResize`, `FormCreate` handlers, legacy style services, items editors, design-time component editors, etc.
4. Legacy form/package files that need rebuilding or replacing (`.dpk` → `.lpk`; DFM layouts may need LCL conversion; Cubx's own forms are code-built).

## 3. Apply the mapping in dependency-safe order

Use [`naming-map.md`](naming-map.md) as data. Its first sections are:

- **Unit map** — legacy unit → Cubx unit(s) / disposition (`1:1`, split, merged, dropped).
- **Type map** — every class/record/enum alias → Cubx type.
- **Routine map** — unit-level routine → Cubx routine or `dropped`.
- **Const / resourcestring map** — constants/vars → Cubx symbol or re-expressed/dropped.
- **Member inventory** — reference classes whose public/published members are preserved (with explicit exception list).
- **Dropped / reshaped surface** and **Port-only public API** — the non-rename adjustments.

Recommended transformation sequence (works well for scripted or AI-assisted edits):

1. **Rename unit references** first using the Unit map. Split mappings matter:
   - `TB2Item` → `CubxItem` (base engine) and `SpTBXItem` → `CubxItem` + `CubxSkinItems` + `CubxToolbar` (skin item/toolbar family).
   - `TB2MRU` + `SpTBXMDIMRU` → `CubxMDIMRU`.
   - `TB2Reg` + `SpTBXReg` → `CubxReg`.
   - `TB2Dock` → `CubxDock`; `TB2ToolWindow` → `CubxToolWindow`; `TB2Toolbar` → `CubxToolbar`; `TB2ExtItems` → `CubxExtItems`; `TB2Hook` → `CubxHook`.
   - `SpTBXDkPanels` → `CubxDockPanels`; `SpTBXControls` → `CubxControls`; `SpTBXEditors` → `CubxEditors`; `SpTBXExtEditors` → `CubxExtEditors`; `SpTBXTabs` → `CubxTabs`; `SpTBXSkins` → `CubxSkins`; `SpTBXDefaultSkins` → `CubxDefaultSkins`; `SpTBXCustomizer` → `CubxCustomizer`; `SpTBXCustomizerForm` → `CubxCustomizerForm`; `SpTBXPageScroller` → `CubxPageScroller`; `SpTBXFormPopupMenu` → `CubxFormPopupMenu`; `SpTBXColorPickerForm` → `CubxColorPickerForm`.
2. **Rename types** via the Type map (class names, enum type names, proc-types, set types). Keep member names untouched.
3. **Rename unit-level routines** via the Routine map, and mapped constants/vars via the Const map. The Const map now lists the actual Cubx symbol where one exists (`-> Cubx...`) and marks `re-expressed`/`dropped` otherwise.
4. **Resolve compile errors caused by dropped/reshaped API** intentionally (see §5). Do not guess a replacement name that is not in `docs/naming-map.md` or `docs/api/`.
5. **Update package/project files**: replace design-time packages with `cubx.lpk` (runtime) and `cubxdsgn.lpk` (design-time); remove legacy package references and search paths.
6. **Rebuild and run** the application with Lazarus 4.8/FPC 3.2.2; fix remaining compile errors in dependency order (foundations first, then controls/forms).

### Safe search/replace tips

- Match whole identifiers (`\bName\b`), not substrings; legacy identifiers like `TTB...`/`SpTBX...` can appear in comments and UI strings too.
- Apply type renames longest-first to avoid partial replacements (e.g. `TTBCustomItem` before `TTBItem`, `TCubxSkin...` distinctions).
- Don't rename member calls based on the Type map; the member inventory says they are preserved unless explicitly listed as dropped.
- Keep Win32 API names as-is (`GetWindowLong`, `SendMessage`, etc.); they are not renamed.
- Treat public `TWinControl` (not `TWincontrol`) as the framework type; reference typos such as `SouceItem` and `AimageIndex` are intentionally preserved.
- After automated edits, grep the source tree for remaining `TB2`/`SpTBX`/`TTB`/`TSpTBX` type and unit identifiers to find leftovers; none should remain in code (comments can be updated separately).

## 4. Key LCL-specific API and behaviour changes

Even when a symbol is mapped, LCL differs from VCL in ways that usually require small application edits:

| Area | What changes |
|---|---|
| Forms/DFMs | Cubx forms are typically built in code (`CubxColorPickerForm`, `CubxCustomizerForm`). Design-time form streaming and DFM handlers (`FormCreate`, component-named handlers) are not carried over one-to-one; move setup into constructors/`OnCreate` in code. |
| `TPopupMenu.Popup` spelling | LCL uses `PopUp`; see `TCubxFormPopupMenu.PopUp`/`PopupEx`. |
| `TImageIndex` | Use the LCL `TImageIndex` alias; Cubx does not re-declare it. |
| `TWinControl` | LCL spelling is `TWinControl` (not `TWincontrol`). |
| `TCubxItem` lineage | The legacy base/concrete item pair collapses to `TCubxItem`; the skin-painted item family is `TCubxSkin...` in `CubxSkinItems`. Use `TCubxSkinItem`/`TCubxSkinSubmenuItem` for skin toolbars/menus. |
| Styles | VCL Styles integration, `StyleName`, custom style services and the `sknDelphiStyle` backend are dropped. Use Cubx skins (`CubxSkins`/`CubxDefaultSkins`) instead. |
| Positions | Use `CubxIniSavePositions`/`CubxIniLoadPositions` (or `CubxDockPanelIni...` for panel layouts) and `CubxRegSavePositions`/`CubxRegLoadPositions` with an `HKEY` root. Names on docks/windows are required. |
| DPI | Call `CubxSetProcessDpiAwareness(True)` early; use `CubxDpi` helpers (`CubxScaleDPI`, `CubxApplyDpiToControl`, etc.). `CubxIsProcessDpiAware` queries the real process awareness (shcore `GetProcessDpiAwareness`, with an older-Windows fallback). |
| Hooks | `InstallHookProc`/`UninstallHookProc` become `CubxInstallHookProc`/`CubxUninstallHookProc`. |
| Design-time | Use `cubx.lpk`/`cubxdsgn.lpk`; palette registration covers 33 components, 3 tab containers and 13 item classes plus the image-index editor. Legacy items editors/component editors/image-name editor are dropped. |

## 5. Handling dropped or reshaped symbols

When the compiler reports an identifier that does not exist after renaming, check `docs/naming-map.md` **"Dropped / reshaped surface"** and the unit-specific `docs/api/` page:

| If the legacy code uses... | Do this instead |
|---|---|
| `ImageName` on items/labels/buttons/edit items | Use `ImageIndex` + an assigned `Images: TCustomImageList`; named-image lists are not available in LCL. |
| `Padding` on panels/group boxes | Use LCL layout/alignment/anchors or explicit internal padding on child controls. |
| `AutoDropDownWidth` on combo boxes | Call `CubxCalcMaxDropDownWidth(Combo, ...)` (see `CubxEditors`) or keep default sizing. |
| `Ctl3D`, `ParentCtl3D` on page scroller | Remove the assignments; no LCL equivalent. |
| `StyleName`, VCL style services | Switch to Cubx skins (`CubxSkinManager.SetSkin`, `TCubxSkinOptions`). |
| `OnCanResize` publication | Use `TCubxCanResizeEvent` where the event type is still exposed (e.g. panel `OnMoving`); otherwise handle resize in normal LCL events. |
| `FormCreate` / DFM-named handlers on Cubx forms | Rebuild setup in constructors or assign handlers explicitly in code. |
| `TSpBorderIcon(s)` | Use LCL `TBorderIcon`/`BorderIcons`. |
| `TSpTBXSkinPartsType` enum | Use `TCubxSkinOptionCategory.Body/Borders/TextColor`. |
| `TTBAnimationDirection` | Animation is dropped in the LCL-only port; form popups appear immediately unless the application assigns `CubxAnimateWindowProc`. |
| `CM_CUBXFONTCHANGED` / VCL `CM_BASE` messages | Use the equivalent LCL message (`CM_FONTCHANGED`) or the existing Cubx message constants; no legacy `CM_BASE` exists. |
| Legacy XML-style `SKIN`/theme files | Use Cubx skin option files via `TCubxSkinManager.LoadFromFile`/`SaveToFile` or built-in skins. |

If a legacy symbol is not mentioned in `docs/naming-map.md` at all, treat it as unsupported and adapt the code manually; do not invent a Cubx symbol.

## 6. Suggested AI-agent checklist

1. [ ] Read `AGENTS.md`, `docs/architecture.md` and this guide.
2. [ ] Parse `docs/naming-map.md` into unit/type/routine/const rename tables; exclude `dropped`/`re-expressed` entries.
3. [ ] Update `uses` clauses; add required Cubx units (e.g. `CubxDefaultSkins` for built-in skins).
4. [ ] Apply type and routine renames whole-word, longest-first; leave member calls unchanged.
5. [ ] Compile; for each unresolved identifier, classify it against **Dropped / reshaped surface** and apply the replacement above.
6. [ ] Update project packages, component registration and persistence/DPI initialization.
7. [ ] Run the application's tests and smoke flows (docking, persistence load/save, skin switch, DPI startup).
8. [ ] Verify no `TB2*`/`SpTBX*` code identifiers remain and **no legacy reference source was copied** into the application.
9. [ ] Record any intentional behaviour change caused by a dropped member/enum in the application's changelog.

## 7. Validation examples

- **Dock positions:** call `CubxIniSavePositions(Form, 'layout.ini', 'Main_')` on close and `CubxIniLoadPositions(Form, 'layout.ini', 'Main_')` after the form and named docks are created. For dockable panels use `CubxDockPanelIniSavePositions`/`CubxDockPanelIniLoadPositions`.
- **Skins:** replace a style name assignment with `CubxSkinManager.SetSkin('Office 2007 Blue')` (include `CubxDefaultSkins`) or assign a `TCubxSkinSwitcher.Skin`.
- **DPI:** replace ad-hoc scaling math with `CubxScaleDPI`/`CubxScaleDPIForWindow` and call `CubxSetProcessDpiAwareness(True)` at startup.

## 8. Documentation to consult while migrating

- [`naming-map.md`](naming-map.md) — the authoritative identifier mapping and dropped/reshaped list.
- [`docs/api/index.md`](api/index.md) — exact unit interfaces.
- [`docs/architecture.md`](architecture.md) — unit layers and concepts.
- [`docs/limitations.md`](limitations.md) — known gaps and generated/source notes.
- [`docs/guides/`](index.md) — docking/persistence, items/toolbars, skins/customizer, controls/editors/tabs, form popups/MRU, HighDPI.
