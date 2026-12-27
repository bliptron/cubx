# Naming map

Living 1:1 refactoring map between the reference trees and the Cubx
port (PLAN 5.2). Every mapped identifier is a `ref -> port` pair,
machine-readable enough to drive a scripted search-and-replace
refactor. Because member names, enum values and Win32 API names are
preserved, the refactor renames types/units/routines only. Entries
marked `dropped` or `re-expressed` are intentional decisions and are
summarised in "Dropped / reshaped surface" below; identifiers added
by the port without a reference counterpart are listed in "Port-only
public API" below.

Naming rules (locked):

- Units: `Cubx<Unit>.pas`. Types/routines/unit-local helpers carry
  the `Cubx` prefix; unit-local consts are `CUBX_*` uppercase.
- Controls: plain `TCubx<X>`; the skin-painted family carries
  `TCubxSkin<X>` (see the notes for the exceptions).
- Members (properties, methods, events) keep the reference names,
  including the reference typos (`SouceItem`, `AimageIndex`); the
  `TWincontrol` typo is NOT mirrored - the port uses the framework
  type `TWinControl`.
- Enum values keep the reference names (content mirror).
- Win32 API externals keep the API names.
- Status: a listed port name = MAPPED; `dropped` = no port
  counterpart, flagged with the decision that covers it.
- Line budget: entries wrap at 81 bytes; the kind tag is omitted
  on a type entry only when the identifiers are too long to fit.

Living document: updated as the API crystallises; the final
revision is the cutover gate for the application refactor.

## Unit map

| Reference unit | Port unit(s) | Disposition |
|----------------|--------------|-------------|
| TB2Acc | - | DROPPED |
| TB2Anim | - | DROPPED |
| TB2Common | CubxCommon | MERGED |
| TB2Consts | - | MERGED |
| TB2Dock | CubxDock | 1:1 |
| TB2DsgnConvertOptions | - | DROPPED |
| TB2DsgnConverter | - | DROPPED |
| TB2DsgnItemEditor | - | DROPPED |
| TB2ExtItems | CubxExtItems | 1:1 |
| TB2Hook | CubxHook | 1:1 |
| TB2Item | CubxItem | SPLIT |
| TB2MDI | - | DROPPED |
| TB2MRU | CubxMDIMRU | MERGED |
| TB2OleMarshal | - | DROPPED |
| TB2Reg | CubxReg | MERGED |
| TB2ToolWindow | CubxToolWindow | 1:1 |
| TB2Toolbar | CubxToolbar | 1:1 |
| TB2Version | - | DROPPED |
| SpTBXColorPickerForm | CubxColorPickerForm | 1:1 |
| SpTBXControls | CubxControls | 1:1 |
| SpTBXCustomizer | CubxCustomizer | 1:1 |
| SpTBXCustomizerForm | CubxCustomizerForm | 1:1 |
| SpTBXDefaultSkins | CubxDefaultSkins | 1:1 |
| SpTBXDkPanels | CubxDockPanels | 1:1 |
| SpTBXEditors | CubxEditors | 1:1 |
| SpTBXExtEditors | CubxExtEditors | 1:1 |
| SpTBXFormPopupMenu | CubxFormPopupMenu | 1:1 |
| SpTBXImageList | CubxImageList | 1:1 |
| SpTBXItem | CubxItem + CubxSkinItems + CubxToolbar | SPLIT |
| SpTBXMDIMRU | CubxMDIMRU | MERGED |
| SpTBXPageScroller | CubxPageScroller | 1:1 |
| SpTBXReg | CubxReg | MERGED |
| SpTBXSkins | CubxSkins | 1:1 |
| SpTBXTabs | CubxTabs | 1:1 |
| (none) | CubxCommon | NEW |
| (none) | CubxDpi | NEW |

Unit-map notes:

- TB2Acc: D7 deferred - accessibility; no LCL framework (PLAN 5.4)
- TB2Anim: animation surface dropped (no animation helper in the LCL-only port)
- TB2Common: helpers redistributed to CubxCommon + consuming units
- TB2Consts: resourcestrings re-expressed as plain consts or inline literals (no
  resourcestring precedent in the port)
- TB2DsgnConvertOptions: Delphi design machinery; the Lazarus design package
  replaces it (item 10)
- TB2DsgnConverter: Delphi design machinery; the Lazarus design package replaces
  it (item 10)
- TB2DsgnItemEditor: Delphi design machinery; the Lazarus design package replaces
  it (item 10)
- TB2Item: base item/viewer family; the skin family lives in SpTBXItem ->
  CubxSkinItems/CubxToolbar
- TB2MDI: D7 deferred - MDI handler (PLAN 5.2 names it explicitly)
- TB2MRU: merged with SpTBXMDIMRU
- TB2OleMarshal: Delphi OLE marshalling base; no LCL counterpart
- TB2Reg: merged with SpTBXReg
- TB2Version: version-info unit; the port carries no version unit
- SpTBXItem: skin item family -> CubxSkinItems; skin toolbar/dock/title family ->
  CubxToolbar; base glue -> CubxItem
- SpTBXMDIMRU: merged with TB2MRU
- SpTBXReg: merged with TB2Reg
- CubxCommon: shared types/helpers; also hosts the animation helper and
  TCubxFontSettings
- CubxDpi: new - HighDPI/multi-monitor support (PLAN 5.3); no reference
  counterpart

## Type map

Every type declared in a reference interface section, grouped by
reference unit. Kind tags: class / record / enum / proc-type /
class-of / forward / other. Dropped units are listed as a group.

### TB2Acc - dropped (D7 - accessibility deferred (PLAN 5.4))

- `TTBVariant` (other) -> dropped (D7 - accessibility deferred (PLAN 5.4))
- `TTBCustomAccObject` (class) -> dropped
    (D7 - accessibility deferred (PLAN 5.4))
- `TTBViewAccObject` (class) -> dropped (D7 - accessibility deferred (PLAN 5.4))
- `TTBItemViewerAccObject` (class) -> dropped
    (D7 - accessibility deferred (PLAN 5.4))

### TB2Anim - dropped

- `TTBAnimationDirection` (enum) -> dropped
    (animation surface dropped; no replacement helper)

### TB2Common -> CubxCommon

- `THandleWMPrintNCPaintProc` (proc-type) -> dropped (print support not ported)
- `TPaintHandlerProc` (proc-type) -> dropped (print support not ported)
- `TScalingFunction` (proc-type) -> dropped (internal helper; not ported)
- `TListItemType` (other) -> dropped (internal helper; not ported)
- `TControlHelper` (class) -> dropped (internal helper; not ported)

### TB2Dock -> CubxDock

- `TTBCustomForm` (other) -> `TCubxCustomForm`
- `TTBDockBoundLinesValues` (enum) -> `TCubxDockBoundLinesValues`
- `TTBDockBoundLines` (other) -> `TCubxDockBoundLines`
- `TTBDockPosition` (enum) -> `TCubxDockPosition`
- `TTBDockType` (enum) -> `TCubxDockType`
- `TTBDockableTo` (other) -> `TCubxDockableTo`
- `TTBCustomDockableWindow` (forward) -> `TCubxCustomDockableWindow`
- `TTBBasicBackground` (forward) -> `TCubxBasicBackground`
- `TTBInsertRemoveEvent` (proc-type) -> `TCubxInsertRemoveEvent`
- `TTBRequestDockEvent` (proc-type) -> `TCubxRequestDockEvent`
- `TTBDock` (class) -> `TCubxDock`
- `TTBToolWindowNCRedrawWhatElement` -> `TCubxToolWindowNCRedrawWhatElement`
- `TTBToolWindowNCRedrawWhat` (other) -> `TCubxToolWindowNCRedrawWhat`
- `TTBFloatingWindowParentClass` (class-of) -> `TCubxFloatingWindowParentClass`
- `TTBFloatingWindowParent` (class) -> `TCubxFloatingWindowParent`
- `TTBDockChangingEvent` (proc-type) -> `TCubxDockChangingEvent`
- `TTBDragHandleStyle` (enum) -> `TCubxDragHandleStyle`
- `TTBDockMode` (enum) -> `TCubxDockMode`
- `TTBFloatingMode` (enum) -> `TCubxFloatingMode`
- `TTBSizeHandle` (enum) -> `TCubxSizeHandle`
- `TTBPositionExtraData` (other) -> `TCubxPositionExtraData`
- `TTBPositionReadIntProc` (proc-type) -> `TCubxPositionReadIntProc`
- `TTBPositionReadStringProc` (proc-type) -> `TCubxPositionReadStringProc`
- `TTBPositionWriteIntProc` (proc-type) -> `TCubxPositionWriteIntProc`
- `TTBPositionWriteStringProc` (proc-type) -> `TCubxPositionWriteStringProc`
- `TTBReadPositionData` (record) -> `TCubxReadPositionData`
- `TTBWritePositionData` (record) -> `TCubxWritePositionData`
- `TTBDockableWindowStyles` (enum) -> `TCubxDockableWindowStyles`
- `TTBShrinkMode` (enum) -> `TCubxShrinkMode`
- `TTBBackground` (class) -> `TCubxBackground`

### TB2DsgnConvertOptions - dropped (Delphi design machinery (item 10))

- `TTBConvertOptionsForm` (class) -> dropped (Delphi design machinery (item 10))

### TB2DsgnConverter - dropped (Delphi design machinery (item 10))

- `TTBConverterForm` (class) -> dropped (Delphi design machinery (item 10))

### TB2DsgnItemEditor - dropped (Delphi design machinery (item 10))

- `TTBItemEditForm` (class) -> dropped (Delphi design machinery (item 10))
- `TTBItemsEditor` (class) -> dropped (Delphi design machinery (item 10))
- `TTBItemsPropertyEditor` (class) -> dropped (Delphi design machinery (item 10))

### TB2ExtItems -> CubxExtItems

- `TTBEditItemOption` (enum) -> `TCubxEditItemOption`
- `TTBEditItemOptions` (other) -> `TCubxEditItemOptions`
- `TTBEditItem` (forward) -> `TCubxEditItem`
- `TTBEditItemViewer` (forward) -> `TCubxEditItemViewer`
- `TTBAcceptTextEvent` (proc-type) -> `TCubxAcceptTextEvent`
- `TTBBeginEditEvent` (proc-type) -> `TCubxBeginEditEvent`
- `TTBEditAction` (class) -> `TCubxEditAction`
- `TTBEditItemActionLink` (class) -> `TCubxEditItemActionLink`
- `TTBVisibilityToggleItem` (class) -> `TCubxVisibilityToggleItem`

### TB2Hook -> CubxHook

- `THookProcCode` (enum) -> `TCubxHookProcCode`
- `THookProcCodes` (other) -> `TCubxHookProcCodes`
- `THookProc` (proc-type) -> `TCubxHookProc`

### TB2Item -> CubxItem

- `TTBCustomItem` (forward) -> `TCubxItem`
- `TTBCustomItemClass` (class-of) -> `TCubxItemClass`
- `TTBCustomItemActionLink` (forward) -> `TCubxItemActionLink`
- `TTBCustomItemActionLinkClass` (class-of) -> `TCubxItemActionLinkClass`
- `TTBItemViewer` (forward) -> `TCubxItemViewer`
- `TTBItemViewerClass` (class-of) -> `TCubxItemViewerClass`
- `TTBPopupWindow` (forward) -> `TCubxPopupWindow`
- `TTBPopupWindowClass` (class-of) -> `TCubxPopupWindowClass`
- `TTBView` (forward) -> `TCubxView`
- `TTBDoneAction` (enum) -> `TCubxDoneAction`
- `TTBDoneActionData` (record) -> `TCubxDoneActionData`
- `TTBInsertItemProc` (proc-type) -> `TCubxInsertItemProc`
- `TTBItemChangedAction` (enum) -> `TCubxItemChangedAction`
- `TTBItemChangedProc` (proc-type) -> `TCubxItemChangedProc`
- `TTBItemDisplayMode` (enum) -> `TCubxItemDisplayMode`
- `TTBItemOption` (enum) -> `TCubxItemOption`
- `TTBItemOptions` (other) -> `TCubxItemOptions`
- `TTBItemStyle` (enum) -> `TCubxItemStyle`
- `TTBPopupAlignment` (enum) -> `TCubxPopupAlignment`
- `TTBPopupEvent` (proc-type) -> `TCubxPopupEvent`
- `TTBSelectEvent` (proc-type) -> `TCubxSelectEvent`
- `TTBImageChangeLink` (class) -> `TCubxImageChangeLink`
- `TImageIndex` (other) -> `TImageIndex`
- `TTBBaseAccObject` (class) -> dropped (D7 - accessibility base object)
- `TTBViewOrientation` (enum) -> `TCubxViewOrientation`
- `TTBEnterToolbarLoopOptions` (enum) -> `TCubxEnterToolbarLoopOptions`
- `TTBViewState` (enum) -> `TCubxViewState`
- `TTBViewStyle` (enum) -> `TCubxViewStyle`
- `TTBViewTimerID` (enum) -> `TCubxViewTimerID`
- `TTBViewClass` (class-of) -> `TCubxViewClass`
- `TTBRootItemClass` (class-of) -> `TCubxRootItemClass`
- `TTBRootItem` (forward) -> `TCubxRootItem`
- `TTBItem` (class) -> `TCubxItem`
- `TTBGroupItem` (class) -> `TCubxGroupItem`
- `TTBSubmenuItem` (class) -> `TCubxSubmenuItem`
- `TTBSeparatorItem` (class) -> `TCubxSeparatorItem`
- `TTBSeparatorItemViewer` (class) -> `TCubxSeparatorItemViewer`
- `TTBControlItem` (class) -> `TCubxControlItem`
- `TTBPopupView` (class) -> `TCubxPopupView`
- `TTBItemContainer` (class) -> `TCubxItemContainer`
- `TTBPopupMenu` (class) -> `TCubxPopupMenu`
- `TTBCustomImageList` (class) -> `TCubxCustomImageList`
- `TTBImageList` (class) -> `TCubxImageList`

### TB2MDI - dropped (D7 - MDI handler deferred (PLAN 5.2))

- `TTBMDIButtonsItem` (forward) -> dropped (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDISystemMenuItem` (forward) -> dropped
    (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDIHandler` (class) -> dropped (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDIWindowItem` (class) -> dropped (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDISystemMenuItemViewer` (class) -> dropped
    (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDIButtonType` (enum) -> dropped (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDIButtonItem` (class) -> dropped (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDIButtonItemViewer` (class) -> dropped
    (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDISepItem` (class) -> dropped (D7 - MDI handler deferred (PLAN 5.2))
- `TTBMDISepItemViewer` (class) -> dropped (D7 - MDI handler deferred (PLAN 5.2))

### TB2MRU -> CubxMDIMRU

- `TTBMRUListClickEvent` (proc-type) -> `TCubxMRUListClickEvent`
- `TTBMRUList` (class) -> `TCubxMRUList`
- `TTBMRUListItem` (class) -> `TCubxMRUListItem`

### TB2OleMarshal - dropped (Delphi OLE marshalling base)

- `TTBStandardOleMarshalObject` (class) -> dropped (Delphi OLE marshalling base)

### TB2ToolWindow -> CubxToolWindow

- `TTBToolWindow` (class) -> `TCubxToolWindow`

### TB2Toolbar -> CubxToolbar

- `TTBCustomToolbar` (forward) -> `TCubxCustomToolbar`
- `TTBChevronItem` (forward) -> `TCubxChevronItem`
- `TTBChevronItemClass` (class-of) -> `TCubxChevronItemClass`
- `TTBToolbarViewClass` (class-of) -> `TCubxToolbarViewClass`
- `TTBToolbarView` (class) -> `TCubxToolbarView`
- `TTBChevronPriorityForNewItems` (enum) -> `TCubxChevronPriorityForNewItems`
- `TTBToolbar` (class) -> `TCubxToolbar`
- `TTBChevronItemViewer` (class) -> `TCubxChevronItemViewer`

### TB2Version - dropped (version-info unit; not ported)

- `Toolbar2000Version` (other) -> dropped (version-info unit; not ported)
- `Toolbar2000VersionPropText` (other) -> dropped (version-info unit; not ported)
- `TToolbar2000Version` (other) -> dropped (version-info unit; not ported)

### SpTBXColorPickerForm -> CubxColorPickerForm

- `TSpTBXColorPickerDragObject` (class) -> `TCubxColorPickerDragObject`
- `TSpTBXColorEditPopupMenu` (class) -> `TCubxColorEditPopupMenu`
- `TSpTBXColorPickerForm` (class) -> `TCubxColorPickerForm`

### SpTBXControls -> CubxControls

- `TSpTBXTextObject` (forward) -> `TCubxTextObject`
- `TSpTBXPanelBorder` (enum) -> `TCubxPanelBorder`
- `TSpTBXProgressCaption` (enum) -> `TCubxProgressCaption`
- `TSpTBXTickMark` (enum) -> `TCubxTickMark`
- `TSpTBXCanResizeEvent` (proc-type) -> `TCubxCanResizeEvent`
- `TSpTBXCustomPanel` (class) -> `TCubxCustomPanel`
- `TSpTBXPanel` (class) -> `TCubxPanel`
- `TSpTBXCustomGroupBox` (class) -> `TCubxCustomGroupBox`
- `TSpTBXGroupBox` (class) -> `TCubxGroupBox`
- `TSpTBXTextObjectActionLink` (class) -> `TCubxTextObjectActionLink`
- `TSpTBXCustomLabel` (class) -> `TCubxCustomLabel`
- `TSpTBXLabel` (class) -> `TCubxLabel`
- `TSpTBXButtonControl` (class) -> `TCubxButtonControl`
- `TSpTBXCustomCheckButton` (class) -> `TCubxCustomCheckButton`
- `TSpTBXCustomCheckBox` (class) -> `TCubxCustomCheckBox`
- `TSpTBXCheckBox` (class) -> `TCubxCheckBox`
- `TSpTBXCustomRadioButton` (class) -> `TCubxCustomRadioButton`
- `TSpTBXRadioButton` (class) -> `TCubxRadioButton`
- `TSpTBXCustomRadioGroup` (class) -> `TCubxCustomRadioGroup`
- `TSpTBXRadioGroup` (class) -> `TCubxRadioGroup`
- `TSpTBXCustomButton` (class) -> `TCubxCustomButton`
- `TSpTBXButton` (class) -> `TCubxButton`
- `TSpTBXCustomSpeedButton` (class) -> `TCubxCustomSpeedButton`
- `TSpTBXSpeedButton` (class) -> `TCubxSpeedButton`
- `TSpTBXProgressBarChangeEvent` (proc-type) -> `TCubxProgressBarChangeEvent`
- `TSpTBXCustomProgressBar` (class) -> `TCubxCustomProgressBar`
- `TSpTBXProgressBar` (class) -> `TCubxProgressBar`
- `TSpTBXTrackBar` (class) -> `TCubxTrackBar`

### SpTBXCustomizer -> CubxCustomizer

- `TSpTBXCustomizer` (forward) -> `TCubxCustomizer`
- `TShortCutsProcessor` (forward) -> dropped
    (shortcut handling folded into customizer)
- `TSpTBXMenuBarShortcuts` (class) -> `TCubxMenuBarShortcuts`
- `TSpTBXCustomCustomizeForm` (class) -> `TCubxCustomCustomizeForm`
- `TSpTBXCustomizeFormClass` (class-of) -> `TCubxCustomizeFormClass`
- `TSpTBXGetCustomizeFormClassEvent` -> `TCubxGetCustomizeFormClassEvent`
- `TSpTBXExtraOptionsEvent` (proc-type) -> `TCubxExtraOptionsEvent`
- `TSpTBXLayoutExtraOptionsEvent` (proc-type) -> `TCubxLayoutExtraOptionsEvent`
- `TSpTBXIconOptionsChangeEvent` (proc-type) -> `TCubxIconOptionsChangeEvent`
- `TSpTBXAcceptItemEvent` (proc-type) -> `TCubxAcceptItemEvent`

### SpTBXCustomizerForm -> CubxCustomizerForm

- `TSpTBXCustomizeForm` (class) -> `TCubxCustomizeForm`

### SpTBXDefaultSkins -> CubxDefaultSkins

- `TSpTBXAluminumColors` (array) -> `TCubxAluminumColors`
- `TSpTBXAluminumSkin` (class) -> `TCubxAluminumSkin`
- `TSpTBXAthenSkin` (class) -> `TCubxAthenSkin`
- `TSpTBXDreamSkin` (class) -> `TCubxDreamSkin`
- `TSpTBXEosSkin` (class) -> `TCubxEosSkin`
- `TSpTBXHumanSkin` (class) -> `TCubxHumanSkin`
- `TSpTBXLeopardSkin` (class) -> `TCubxLeopardSkin`
- `TSpTBXXitoSkin` (class) -> `TCubxXitoSkin`
- `TSpTBXOfficeXPSkin` (class) -> `TCubxOfficeXPSkin`
- `TSpTBXOffice2003Colors` (array) -> `TCubxOffice2003Colors`
- `TSpTBXOffice2003Skin` (class) -> `TCubxOffice2003Skin`
- `TSpTBXOffice2007Colors` (array) -> `TCubxOffice2007Colors`
- `TSpTBXOffice2007Skin` (class) -> `TCubxOffice2007Skin`
- `TSpTBXOffice2007BlueSkin` (class) -> `TCubxOffice2007BlueSkin`
- `TSpTBXOffice2007BlackSkin` (class) -> `TCubxOffice2007BlackSkin`
- `TSpTBXOffice2007SilverSkin` (class) -> `TCubxOffice2007SilverSkin`

### SpTBXDkPanels -> CubxDockPanels

- `TSpTBXCustomDockablePanel` (forward) -> `TCubxCustomDockablePanel`
- `TSpTBXCustomSplitter` (forward) -> `TCubxCustomSplitter`
- `TSpTBXDockStateRec` (record) -> `TCubxDockStateRec`
- `TSpTBXDockPosition` (enum) -> `TCubxDockPanelPosition`
- `TSpTBXDPResizeType` (enum) -> `TCubxDpResizeType`
- `TSpTBXWindowStateChangedEvent` (proc-type) -> `TCubxWindowStateChangedEvent`
- `TSpTBXCustomMultiDock` (class) -> `TCubxCustomMultiDock`
- `TSpTBXMultiDock` (forward) -> `TCubxMultiDock`
- `TSpTBXDockablePanelButtonOptions` (class) -> `TCubxDockablePanelButtonOptions`
- `TSpTBXDockablePanelToolbar` (class) -> `TCubxDockablePanelToolbar`
- `TSpTBXDockablePanel` (class) -> `TCubxDockablePanel`
- `TSpTBXSplitter` (class) -> `TCubxSplitter`

### SpTBXEditors -> CubxEditors

- `TSpTBXSpinType` (enum) -> `TCubxSpinType`
- `TSpTBXEditItemViewer` (forward) -> `TCubxSkinEditItemViewer`
- `TSpTBXSpinEditViewer` (forward) -> `TCubxSkinSpinEditViewer`
- `TSpTBXEditChangeEvent` (proc-type) -> `TCubxEditChangeEvent`
- `TSpTBXEditAcceptTextEvent` (proc-type) -> `TCubxEditAcceptTextEvent`
- `TSpTBXEditGetTextEvent` (proc-type) -> `TCubxEditGetTextEvent`
- `TSpTBXBeginEditEvent` (proc-type) -> `TCubxSkinBeginEditEvent`
- `TSpTBXEditMessageEvent` (proc-type) -> `TCubxEditMessageEvent`
- `TSpTBXDrawListItemEvent` (proc-type) -> `TCubxDrawListItemEvent`
- `TSpTBXEditButton` (class) -> `TCubxEditButton`
- `TSpTBXSpinButton` (class) -> `TCubxSpinButton`
- `TSpTBXUnicodeEdit` (class) -> `TCubxUnicodeEdit`
- `TSpTBXEdit` (class) -> `TCubxEdit`
- `TSpTBXCustomButtonEdit` (class) -> `TCubxCustomButtonEdit`
- `TSpTBXButtonEdit` (class) -> `TCubxButtonEdit`
- `TSpTBXSpinEditOptions` (class) -> `TCubxSpinEditOptions`
- `TSpTBXSpinEdit` (class) -> `TCubxSpinEdit`
- `TSpTBXComboBox` (class) -> `TCubxComboBox`
- `TSpTBXListBox` (class) -> `TCubxListBox`
- `TSpTBXCheckListBox` (class) -> `TCubxCheckListBox`
- `TSpTBXEditItem` (class) -> `TCubxSkinEditItem`
- `TEditClass` (class-of) -> `TCubxEditClass`
- `TSpTBXSpinEditItem` (class) -> `TCubxSkinSpinEditItem`

### SpTBXExtEditors -> CubxExtEditors

- `TSpTBXColorListBoxStyle` (enum) -> `TCubxColorListBoxStyle`
- `TSpTBXColorListBoxStyles` (other) -> `TCubxColorListBoxStyles`
- `TSpTBXColorEditButton` (class) -> `TCubxColorEditButton`
- `TSpTBXColorEdit` (class) -> `TCubxColorEdit`
- `TSpTBXFontPitch` (enum) -> `TCubxFontPitch`
- `TSpTBXFontPitchSet` (other) -> `TCubxFontPitchSet`
- `TSpTBXFontType` (enum) -> `TCubxFontType`
- `TSpTBXFontTypeSet` (other) -> `TCubxFontTypeSet`
- `TSpTBXFontComboBoxPreview` (class) -> `TCubxFontComboBoxPreview`
- `TSpTBXFontComboBox` (class) -> `TCubxFontComboBox`
- `TSpTBXColorListBox` (class) -> `TCubxColorListBox`

### SpTBXFormPopupMenu -> CubxFormPopupMenu

- `TSpTBXFormPopupMenu` (forward) -> `TCubxFormPopupMenu`
- `TSpTBXCustomWrapperPopupForm` (forward) -> `TCubxCustomWrapperPopupForm`
- `TSpTBXPopupAnimationType` (enum) -> `TCubxPopupAnimationType`
- `TSpTBXPopupBorderStyleType` (enum) -> `TCubxPopupBorderStyleType`
- `TSpTBXPopupFormState` (record) -> `TCubxPopupFormState`
- `TSpTBXRollDownEvent` (proc-type) -> `TCubxRollDownEvent`
- `TSpTBXRollUpEvent` (proc-type) -> `TCubxRollUpEvent`
- `TSpTBXGetFormClassEvent` (proc-type) -> `TCubxGetFormClassEvent`
- `TSpTBXPopupSizeGrip` (class) -> `TCubxPopupSizeGrip`
- `TSpTBXWrapperPopupForm` (class) -> `TCubxWrapperPopupForm`

### SpTBXImageList -> CubxImageList

- `TSpTBXImageList` (forward) -> `TCubxImageList`

### SpTBXItem -> CubxItem + CubxSkinItems + CubxToolbar

- `TSpTBXCustomItem` (forward) -> `TCubxSkinCustomItem`
- `TSpTBXToolbar` (forward) -> `TCubxSkinToolbar`
- `TSpTBXStatusToolbar` (forward) -> `TCubxSkinStatusToolbar`
- `TSpTBXPopupMenu` (forward) -> `TCubxSkinPopupMenu`
- `TSpTBXPaintStage` (enum) -> `TCubxPaintStage`
- `TSpTBXToolbarDisplayMode` (enum) -> `TCubxToolbarDisplayMode`
- `TSpTBXToolbarState` (enum) -> `TCubxToolbarState`
- `TSpTBXToolbarStates` (other) -> `TCubxToolbarStates`
- `TSpBorderIcon` (enum) -> dropped (LCL TBorderIcon used instead)
- `TSpBorderIcons` (other) -> dropped (LCL TBorderIcons used instead)
- `TTextWrapping` (enum) -> `TCubxTextWrapping`
- `TSpTBXSearchItemViewerType` (enum) -> `TCubxSearchItemViewerType`
- `TSpTBXGetImageIndexEvent` (proc-type) -> `TCubxGetImageIndexEvent`
- `TSpTBXDrawEvent` (proc-type) -> `TCubxDrawEvent`
- `TSpTBXDrawImageEvent` (proc-type) -> `TCubxDrawImageEvent`
- `TSpTBXDrawItemEvent` (proc-type) -> `TCubxDrawItemEvent`
- `TSpTBXDrawPosEvent` (proc-type) -> `TCubxDrawPosEvent`
- `TSpTBXDrawTextEvent` (proc-type) -> `TCubxDrawTextEvent`
- `TSpTBXDrawHintEvent` (proc-type) -> `TCubxDrawHintEvent`
- `TSpTBXItemNotificationEvent` (proc-type) -> `TCubxItemNotificationEvent`
- `TSpTBXRadioGroupFillStringsEvent` -> `TCubxRadioGroupFillStringsEvent`
- `TSpTBXPopupEvent` (proc-type) -> `TCubxSkinPopupEvent`
- `TSpTBXFontSize` (other) -> `TCubxFontSize`
- `TSpTBXFontSettings` (class) -> `TCubxFontSettings`
- `TSpTBXCustomDragObject` (class) -> `TCubxCustomDragObject`
- `TSpTBXItemDragObject` (forward) -> `TCubxItemDragObject`
- `TSpTBXCustomItemActionLink` (forward) -> `TCubxSkinCustomItemActionLink`
- `TSpTBXCustomControl` (forward) -> dropped
    (base wrapper not ported; LCL bases direct)
- `TSpTBXItemViewer` (class) -> `TCubxSkinItemViewer`
- `TSpTBXItem` (class) -> `TCubxSkinItem`
- `TSpTBXRootItem` (class) -> `TCubxSkinRootItem`
- `TSpTBXSubmenuItem` (class) -> `TCubxSkinSubmenuItem`
- `TSpTBXColorItem` (class) -> `TCubxSkinColorItem`
- `TSpTBXColorItemViewer` (class) -> `TCubxSkinColorItemViewer`
- `TSpTBXCustomLabelItem` (class) -> `TCubxSkinCustomLabelItem`
- `TSpTBXLabelItemViewer` (class) -> `TCubxSkinLabelItemViewer`
- `TSpTBXLabelItem` (class) -> `TCubxSkinLabelItem`
- `TSpTBXSeparatorItem` (class) -> `TCubxSkinSeparatorItem`
- `TSpTBXSeparatorItemViewer` (class) -> `TCubxSkinSeparatorItemViewer`
- `TSpTBXRightAlignSpacerItem` (class) -> `TCubxSkinRightAlignSpacerItem`
- `TSpTBXRadioGroupItem` (class) -> `TCubxRadioGroupItem`
- `TSpTBXSkinGroupItem` (class) -> `TCubxSkinGroupItem`
- `TSpTBXSystemMenuItem` (class) -> `TCubxSkinSystemMenuItem`
- `TSpTBXSystemMenuItemViewer` (class) -> `TCubxSkinSystemMenuItemViewer`
- `TSpTBXRowColCount` (other) -> `TCubxSkinRowColCount`
- `TSpTBXTPGetCellHint` (proc-type) -> `TCubxSkinTPGetCellHint`
- `TSpTBXTPDrawCellImage` (proc-type) -> `TCubxSkinTPDrawCellImage`
- `TSpTBXTPCellClick` (proc-type) -> `TCubxSkinTPCellClick`
- `TSpTBXCPGetColorInfo` (proc-type) -> `TCubxSkinCPGetColorInfo`
- `TSpTBXCustomToolPalette` (class) -> `TCubxSkinCustomToolPalette`
- `TSpTBXToolPalette` (class) -> `TCubxToolPalette`
- `TSpTBXToolViewer` (class) -> `TCubxSkinToolViewer`
- `TSpTBXColorPalette` (class) -> `TCubxSkinColorPalette`
- `TSpTBXItemCache` (class) -> `TCubxItemCache`
- `TSpTBXItemCacheCollection` (class) -> `TCubxItemCacheCollection`
- `TSpTBXDock` (class) -> `TCubxSkinDock`
- `TSpTBXDockClass` (class-of) -> `TCubxSkinDockClass`
- `TSpTBXToolbarView` (class) -> `TCubxSkinToolbarView`
- `TSpTBXToolbarClass` (class-of) -> `TCubxSkinToolbarClass`
- `TSpTBXCustomToolWindow` (class) -> `TCubxSkinCustomToolWindow`
- `TSpTBXToolWindow` (class) -> `TCubxSkinToolWindow`
- `TSpTBXFloatingWindowParent` (class) -> `TCubxSkinFloatingWindowParent`
- `TSpTBXPopupWindow` (class) -> `TCubxSkinPopupWindow`
- `TSpTBXPopupWindowView` (class) -> dropped (folded into TCubxPopupWindow)
- `TSpTBXChevronItem` (class) -> `TCubxSkinChevronItem`
- `TSpTBXChevronItemViewer` (class) -> `TCubxSkinChevronItemViewer`
- `TSpTBXChevronPopupWindow` (class) -> `TCubxSkinChevronPopupWindow`
- `TSpTBXCustomContainer` (class) -> `TCubxSkinCustomContainer`
- `TSpTBXCompoundItemsControl` (class) -> `TCubxSkinCompoundItemsControl`
- `TSpTBXCompoundBar` (class) -> `TCubxSkinCompoundBar`
- `TSpTBXButtonOptions` (class) -> `TCubxSkinButtonOptions`
- `TSpTBXCustomStatusBar` (class) -> `TCubxSkinCustomStatusBar`
- `TSpTBXStatusBar` (class) -> `TCubxSkinStatusBar`
- `TSpTBXCustomTitleBar` (forward) -> `TCubxSkinCustomTitleBar`
- `TSpTBXTitleToolbar` (class) -> `TCubxSkinTitleToolbar`
- `TSpTBXTitleBarButtonOptions` (class) -> `TCubxSkinTitleBarButtonOptions`
- `TSpTBXTitleBar` (class) -> `TCubxSkinTitleBar`
- `TBitmapHint` (class) -> `TCubxBitmapHint`

### SpTBXMDIMRU -> CubxMDIMRU

- `TSpTBXMDIButtonsItem` (forward) -> dropped (D7 - MDI family deferred)
- `TSpTBXMRUListClickEvent` (proc-type) -> `TCubxSkinMRUListClickEvent`
- `TSpTBXMDIHandler` (class) -> dropped (D7 - MDI family deferred)
- `TSpTBXMDIWindowItem` (class) -> dropped (D7 - MDI family deferred)
- `TSpTBXMRUListItem` (class) -> `TCubxSkinMRUListItem`
- `TSpTBXMRUItem` (class) -> `TCubxSkinMRUItem`

### SpTBXPageScroller -> CubxPageScroller

- `TSpTBXPageScrollerOrientation` (enum) -> `TCubxPageScrollerOrientation`
- `TSpTBXPageScrollerButtons` (enum) -> `TCubxPageScrollerButtons`
- `TSpTBXPageScrollerButtonType` (enum) -> `TCubxPageScrollerButtonType`
- `TSpTBXCustomPageScroller` (class) -> `TCubxCustomPageScroller`
- `TSpTBXPageScroller` (class) -> `TCubxPageScroller`

### SpTBXReg -> CubxReg

- `TSpTBXItemsEditor` (class) -> dropped (best-effort editors only (item 10))
- `TSpTBXImageIndexEditor` (class) -> `TCubxImageIndexEditor`
- `TSpTBXImageNameEditor` (class) -> dropped (best-effort editors only (item 10))

### SpTBXSkins -> CubxSkins

- `TSpTBXSkinType` (enum) -> `TCubxSkinType`
- `TSpTBXSkinComponentsType` (enum) -> `TCubxSkinComponentsType`
- `TSpTBXSkinStatesType` (enum) -> `TCubxSkinStatesType`
- `TSpTBXSkinStatesSet` (other) -> `TCubxSkinStatesSet`
- `TSpTBXSkinPartsType` (enum) -> dropped
    (reshaped; TCubxSkinOptionCategory has Body/Borders/TextColor
    fields; the enum had no callers in the reference tree)
- `TSpTBXSkinComponentsIdentEntry` (record) -> `TCubxSkinComponentsIdentEntry`
- `TPPIScale` (proc-type) -> dropped (reshaped; CubxDpi uses integer DPI values)
- `TSpTextRotationAngle` (enum) -> `TCubxTextRotationAngle`
- `TSpTBXTextInfo` (record) -> `TCubxTextInfo`
- `TSpGlyphLayout` (enum) -> `TCubxGlyphLayout`
- `TSpGlowDirection` (enum) -> `TCubxGlowDirection`
- `TSpTBXGlyphPattern` (enum) -> `TCubxGlyphPattern`
- `TSpTBXComboPart` (enum) -> `TCubxComboPart`
- `TSpTBXMenuItemMarginsInfo` (record) -> `TCubxMenuItemMarginsInfo`
- `TSpTBXMenuItemInfo` (record) -> `TCubxMenuItemInfo`
- `TSpTBXColorTextType` (enum) -> `TCubxColorTextType`
- `TSpTBXSkinOptionEntry` (class) -> `TCubxSkinOptionEntry`
- `TSpTBXSkinOptionCategory` (class) -> `TCubxSkinOptionCategory`
- `TSpTBXSkinOptions` (class) -> `TCubxSkinOptions`
- `TSpTBXSkinOptionsClass` (class-of) -> `TCubxSkinOptionsClass`
- `TSpTBXSkinsListEntry` (forward) -> `TCubxSkinsListEntry`
- `TSpTBXSkinsDictionary` (other) -> dropped (reshaped; TCubxSkinsList storage)
- `TSpTBXSkinsDictionaryPair` (other) -> dropped
    (reshaped; TCubxSkinsList storage)
- `TSpTBXSkinManager` (forward) -> `TCubxSkinManager`
- `TSpTBXSkinSwitcher` (class) -> `TCubxSkinSwitcher`
- `TSpPrintWindow` (proc-type) -> dropped (print support not ported)

### SpTBXTabs -> CubxTabs

- `TSpTBXTabPosition` (enum) -> `TCubxTabPosition`
- `TSpTBXTabCloseButton` (enum) -> `TCubxTabCloseButton`
- `TSpTBXTabChangeEvent` (proc-type) -> `TCubxTabChangeEvent`
- `TSpTBXTabChangingEvent` (proc-type) -> `TCubxTabChangingEvent`
- `TSpTBXTabClosingEvent` (proc-type) -> `TCubxTabClosingEvent`
- `TSpTBXTabToolbar` (forward) -> `TCubxTabToolbar`
- `TSpTBXCustomTabSet` (forward) -> `TCubxCustomTabSet`
- `TSpTBXCustomTabControl` (forward) -> `TCubxCustomTabControl`
- `TSpTBXTabSheet` (forward) -> `TCubxTabSheet`
- `TSpTBXTabItemDragObject` (class) -> `TCubxTabItemDragObject`
- `TSpTBXTabItem` (class) -> `TCubxTabItem`
- `TSpTBXTabItemViewer` (class) -> `TCubxTabItemViewer`
- `TSpTBXTabToolbarDock` (class) -> `TCubxTabToolbarDock`
- `TSpTBXTabToolbarView` (class) -> `TCubxTabToolbarView`
- `TSpTBXTabSet` (class) -> `TCubxTabSet`
- `TSpTBXTabControl` (class) -> `TCubxTabControl`

## Routine map

Unit-level routine declarations (interface sections), grouped by
reference unit. Overloads fold into one entry with the count.

### TB2Acc - dropped (D7 - accessibility deferred (PLAN 5.4))

### TB2Anim

- `TBStartAnimation` -> dropped (animation surface dropped)
- `TBUpdateAnimation` -> dropped (animation surface dropped)
- `TBEndAnimation` -> dropped (animation surface dropped)
- `TBIsAnimationInProgress` -> dropped (animation surface dropped)

### TB2Common

- `AddToFrontOfList` -> dropped (folded into item priority-list handling)
- `AddToList` -> `CubxAddToList`
- `ApplicationIsActive` -> dropped (not ported; no consumer)
- `AreFlatMenusEnabled` -> `CubxAreFlatMenusEnabled`
- `AreKeyboardCuesEnabled` -> `CubxAreKeyboardCuesEnabled`
- `CallLockSetForegroundWindow` -> `CubxCallLockSetForegroundWindow`
- `CallTrackMouseEvent` -> `CubxCallTrackMouseEvent`
    (CubxCommon; dynamic user32 import used by the dock/toolbar
    mouse-leave helpers)
- `CharToLower` -> dropped (native/FPC equivalent or folded)
- `ClipToLongint` -> dropped (native/FPC equivalent or folded)
- `CreateHalftoneBrush` -> `CubxCreateHalftoneBrush`
- `CreateMonoBitmap` -> `CubxCreateMonoBitmap`
- `CreateRotatedFont` -> `CubxCreateRotatedFont`
- `DoubleBufferedRepaint` -> dropped (LCL DoubleBuffered property)
- `DrawHalftoneInvertRect` -> `CubxDrawHalftoneInvertRect`
- `DrawRotatedText` -> `CubxDrawRotatedText`
- `DrawSmallWindowCaption` -> dropped (caption painting inline (CubxDock))
- `DrawTextStr` -> dropped (folded into CubxMeasureText)
- `EscapeAmpersands` -> `CubxEscapeAmpersands`
- `FillRectWithGradient` -> `CubxFillGradient`
- `FindAccelChar` -> `CubxFindAccelChar`
- `FreeAndNil` -> `FreeAndNil`
- `GetInputLocaleCodePage` -> dropped (Win32 wrapper folded into callers)
- `GetMenuShowDelay` -> `GetMenuShowDelay`
- `GetMessagePosAsPoint` -> `CubxGetMessagePosAsPoint`
- `GetRectOfMonitorContainingPoint` -> `CubxGetRectOfMonitorContainingPoint`
- `GetRectOfMonitorContainingRect` -> `CubxGetRectOfMonitorContainingRect`
- `GetRectOfMonitorContainingWindow` -> `CubxGetRectOfMonitorContainingWindow`
- `GetRectOfPrimaryMonitor` -> `CubxGetRectOfPrimaryMonitor`
- `GetSystemNonClientMetrics` -> dropped (Win32 wrapper folded into callers)
- `GetSystemParametersInfoBool` -> dropped (Win32 wrapper folded into callers)
- `GetTextExtentPoint32Str` -> dropped (folded into CubxMeasureText)
- `GetTextHeight` -> dropped (folded into CubxMeasureText)
- `GetTextWidth` -> `CubxGetTextWidth`
- `HandleWMPrint` -> dropped (print support not ported)
- `HandleWMPrintClient` -> dropped (print support not ported)
- `IsWindowsXP` -> `CubxIsWindowsXP`
- `InitTrackMouseEvent` -> dropped (TrackMouseEvent used inline)
- `InvalidPoint` -> dropped (native/FPC equivalent or folded)
- `IsFillRectWithGradientAvailable` -> dropped (folded into CubxFillGradient)
- `Max` -> `Max`
- `Min` -> `Min`
- `MethodsEqual` -> `CubxMethodsEqual`
- `NeedToPlaySound` -> `CubxNeedToPlaySound`
- `PlaySystemSound` -> `CubxPlaySystemSound`
- `ProcessPaintMessages` -> `CubxProcessPaintMessages`
- `RaiseLastOSError` -> dropped (FPC native (SysUtils))
- `RemoveMessages` -> `RemoveMessages`
- `RemoveFromList` -> `CubxRemoveFromList`
- `SelectNCUpdateRgn` -> `CubxSelectNCUpdateRgn`
- `StripAccelChars` -> `CubxStripAccelChars`
- `StripTrailingPunctuation` -> `CubxStripTrailingPunctuation`
- `TextOutStr` -> dropped (folded into CubxMeasureText)
- `UsingMultipleMonitors` -> `CubxUsingMultipleMonitors`
- `SpDrawDisabled` -> dropped (folded into port painting code)
- `SpDrawIconShadow` -> `CubxDrawIconShadow`
- `SpIsVirtualImageList` -> dropped (LCL ImgList virtual lists native (PLAN 5.4))
- `SpDrawVirtualImageList` -> `CubxDrawVirtualImageList`
- `SpGetScaledVirtualImageListSize` -> `CubxGetScaledVirtualImageListSize`

### TB2Dock

- `TBRegLoadPositions` -> `CubxRegLoadPositions`
- `TBRegSavePositions` -> `CubxRegSavePositions`
- `TBIniLoadPositions` (x2) -> `CubxIniLoadPositions`
- `TBIniSavePositions` (x2) -> `CubxIniSavePositions`
- `TBCustomLoadPositions` -> `CubxCustomLoadPositions`
- `TBCustomSavePositions` -> `CubxCustomSavePositions`
- `TBGetDockTypeOf` -> `CubxGetDockTypeOf`
- `TBGetToolWindowParentForm` -> `CubxGetToolWindowParentForm`
- `TBValidToolWindowParentForm` -> `CubxValidToolWindowParentForm`

### TB2DsgnConverter - dropped (Delphi design machinery (item 10))

### TB2DsgnItemEditor - dropped (Delphi design machinery (item 10))

### TB2Hook

- `InstallHookProc` -> `CubxInstallHookProc`
- `UninstallHookProc` -> `CubxUninstallHookProc`

### TB2Item

- `TBGetItems` -> `CubxGetItems`
- `TBInitToolbarSystemFont` -> `CubxInitToolbarSystemFont`

### TB2Reg

- `Register` -> `Register`
- `TBRegisterClasses` -> dropped (LCL RegisterClasses used natively)

### SpTBXColorPickerForm

- `SpScreenShot` -> `CubxScreenShot`
- `SpScreenShotMagnify` -> `CubxScreenShotMagnify`

### SpTBXControls

- `SpDrawXPPanel` -> `CubxDrawXPPanel`
- `SpDrawXPPanelBorder` -> `CubxDrawXPPanelBorder`
- `SpDrawXPGroupBox` -> `CubxDrawXPGroupBox`
- `SpDrawXPProgressBar` (x2) -> `CubxDrawXPProgressBar`
- `SpDrawXPTrackBar` -> `CubxDrawXPTrackBar`

### SpTBXCustomizer

- `SpIniEraseSection` -> `CubxIniEraseSection`
- `SpIniSaveStringList` -> `CubxIniSaveStringList`
- `SpIniLoadStringList` -> `CubxIniLoadStringList`
- `SpRegSaveStringList` -> `CubxRegSaveStringList`
- `SpRegLoadStringList` -> `CubxRegLoadStringList`
- `SpLoadFormState` -> `CubxLoadFormState`
- `SpSaveFormState` -> `CubxSaveFormState`
- `SpLoadLayoutList` -> `CubxLoadLayoutList`
- `SpLoadLayout` -> `CubxLoadLayout`
- `SpSaveLayout` -> `CubxSaveLayout`
- `SpLoadItems` -> `CubxLoadItems`
- `SpSaveItems` -> `CubxSaveItems`
- `SpCustomizerGetWideCaption` -> `CubxCustomizerGetWideCaption`
- `SpCreateUniqueSeparator` -> `CubxCreateUniqueSeparator`

### SpTBXDkPanels

- `SpDrawXPDockablePanelTitleBar` -> dropped
    (XP-era drawing; LCL canvas painting)
- `SpDrawXPDockablePanelBody` -> dropped (XP-era drawing; LCL canvas painting)
- `SpTBRegLoadPositions` -> `CubxRegLoadPositions`
- `SpTBRegSavePositions` -> `CubxRegSavePositions`
- `SpTBIniLoadPositions` (x2) -> `CubxIniLoadPositions`
- `SpTBIniSavePositions` (x2) -> `CubxIniSavePositions`

### SpTBXEditors

- `SpCalcMaxDropDownWidth` -> `CubxCalcMaxDropDownWidth`
- `SpFocusEditItem` -> `CubxFocusEditItem`
- `SpCanEditFrameBeHotTracked` -> `CubxCanEditFrameBeHotTracked`
- `SpDrawXPEditButton` -> `CubxDrawXPEditButton`
- `SpDrawXPComboButton` -> `CubxDrawXPComboButton`
- `SpDrawXPSpinButton` -> `CubxDrawXPSpinButton`

### SpTBXExtEditors

- `SpFillFontNames` -> `CubxFillFontNames`
- `SpDrawCheckeredBackground` -> `CubxDrawCheckeredBackground`
- `SpDrawColorDropDownButton` -> `CubxDrawColorDropDownButton`

### SpTBXImageList

- `SpLoadGlyphs` -> `CubxLoadGlyphs`

### SpTBXItem

- `SpFillItemInfo` -> `CubxFillItemInfo`
- `SpGetBoundsRect` -> `CubxGetBoundsRect`
- `SpGetAllItems` -> `CubxGetAllItems`
- `SpGetMenuMaximumImageSize` -> `CubxGetMenuMaximumImageSize`
- `SpGetItemViewerFromPoint` -> `CubxGetItemViewerFromPoint`
- `SpGetNextItemSameEdge` -> `CubxGetNextItemSameEdge`
- `SpGetFirstRightAlignSpacer` -> `CubxGetFirstRightAlignSpacer`
- `SpGetRightAlignedItems` -> `CubxGetRightAlignedItems`
- `SpInvalidateItem` -> dropped (folded into item-viewer invalidation)
- `SpFindItemViewer` -> `CubxFindItemViewer`
- `SpFindControlItem` -> `CubxFindControlItem`
- `SpGetDropPosItemViewer` (x2) -> `CubxGetDropPosItemViewer`
- `SpIsVerticalToolbar` -> `CubxIsVerticalToolbar`
- `SpIsDockUsingBitmap` -> `CubxIsDockUsingBitmap`
- `SpDrawXPToolbarButton` -> `CubxDrawXPToolbarButton`
- `SpDrawXPMenuItem` -> `CubxDrawXPMenuItem`
- `SpDrawXPMenuSeparator` -> `CubxDrawXPMenuSeparator`
- `SpDrawXPMenuItemImage` -> `CubxDrawXPMenuItemImage`
- `SpDrawXPMenuGutter` -> dropped (XP-era drawing; LCL canvas painting)
- `SpDrawXPMenuPopupWindow` -> `CubxDrawXPMenuPopupWindow`
- `SpDrawXPStatusBar` -> `CubxDrawXPStatusBar`
- `SpDrawXPTitleBar` -> dropped (XP-era drawing; LCL canvas painting)
- `SpDrawXPTitleBarBody` -> dropped (XP-era drawing; LCL canvas painting)
- `SpDrawXPDock` -> `CubxDrawXPDock`
- `SpDrawXPToolbar` (x2) -> `CubxDrawXPToolbar`
- `SpDrawXPToolbarGrip` -> `CubxDrawXPToolbarGrip`
- `SpDrawXPTooltipBackground` -> `CubxDrawXPTooltipBackground`
- `SpInvalidateSpTBXControl` -> dropped (folded into port control invalidation)
- `SpCalcPopupPosition` -> `CubxCalcPopupPosition`
- `SpHMenuGetCaption` -> `CubxHMenuGetCaption`
- `SpHMenuToTBMenuItem` -> dropped (system-menu glue folded into popup units)
- `SpShowSystemPopupMenu` -> dropped (system-menu glue folded into popup units)
- `SpFillSystemSpTBXPopup` -> dropped (system-menu glue folded into popup units)
- `SpShowSystemSpTBXPopupMenu` -> dropped
    (system-menu glue folded into popup units)
- `SpActivateDwmNC` -> dropped (DWM path not ported (NC painted manually))
- `SpIsDwmCompositionEnabled` -> dropped
    (DWM path not ported (NC painted manually))
- `SpCanFocus` -> `CubxCanFocus`
- `SpIsFocused` -> `CubxIsFocused`
- `SpFocusFirstChild` -> `CubxFocusFirstChild`
- `SpFindControl` -> `CubxFindControl`
- `SpFindParent` -> `CubxFindParent`
- `SpHasBorders` -> dropped (folded into port painting code)
- `SpGetFormWindowState` -> `CubxGetFormWindowState`
- `SpSetFormWindowState` -> `CubxSetFormWindowState`
- `SpGetTaskBar` -> `CubxGetTaskBar`
- `SpRecalcNCArea` -> `CubxRecalcNCArea`
- `SpCustomizeAllToolbars` -> `CubxCustomizeAllToolbars`
- `SpBeginUpdateAllToolbars` -> dropped (folded into toolbar BeginUpdate methods)
- `SpEndUpdateAllToolbars` -> dropped (folded into toolbar EndUpdate methods)

### SpTBXPageScroller

- `SpTBXPaintPageScrollButton` -> `CubxPaintPageScrollButton`

### SpTBXReg

- `Register` -> `Register`

### SpTBXSkins

- `SpStyleGetElementObject` -> dropped (VCL style services; no LCL counterpart)
- `SpStyleDrawBitmapElement` -> dropped (VCL style services; no LCL counterpart)
- `SpTBXStyleServices` -> dropped (VCL style services; no LCL counterpart)
- `SkinManager` -> `CubxSkinManager`
- `CurrentSkin` -> `CurrentSkin`
- `SpFillGlassRect` -> dropped (glass painting not ported)
- `SpIsGlassPainting` -> dropped (glass painting not ported; no
    IsGlassPainting method remains in CubxControls)
- `SpDrawParentBackground` -> `CubxDrawParentBackground`
- `SpCreateRotatedFont` -> `CubxCreateRotatedFont`
- `SpDrawRotatedText` -> `CubxDrawRotatedText`
- `SpCalcXPText` (x2) -> `CubxCalcXPText`
- `SpDrawXPGlassText` -> dropped (XP-era drawing; LCL canvas painting)
- `SpDrawXPText` -> `CubxDrawXPText`
- `SpGetTextSize` -> `CubxGetTextSize`
- `SpGetControlTextHeight` -> `CubxGetControlTextHeight`
- `SpGetControlTextSize` -> `CubxGetControlTextSize`
- `SpStripAccelChars` -> `CubxStripAccelChars`
- `SpStripShortcut` -> `CubxStripShortcut`
- `SpStripTrailingPunctuation` -> `CubxStripTrailingPunctuation`
- `SpRectToString` -> `CubxRectToString`
- `SpStringToRect` -> `CubxStringToRect`
- `SpColorToHTML` -> `CubxColorToHTML`
- `SpColorToString` -> `CubxColorToString`
- `SpStringToColor` -> `CubxStringToColor`
- `SpGetRGB` -> `CubxGetRGB`
- `SpRGBToColor` -> `CubxRGBToColor`
- `SpLighten` -> `CubxLighten`
- `SpBlendColors` -> `CubxBlendColors`
- `SpMixColors` -> `CubxMixColors`
- `SpCenterRect` (x2) -> `CubxCenterRect`
- `SpCenterRectHoriz` -> `CubxCenterRectHoriz`
- `SpCenterRectVert` -> `CubxCenterRectVert`
- `SpFillRect` -> `CubxFillRect`
- `SpDrawLine` -> `CubxDrawLine`
- `SpDrawRectangle` (x2) -> `CubxDrawRectangle`
- `SpAlphaBlend` -> dropped (GDI DC blend; port blends colors (CubxBlendColors))
- `SpPaintTo` -> dropped (print support not ported)
- `SpGradient` -> dropped (reshaped; port gradient = CubxFillGradient)
- `SpGradientFill` -> `CubxFillGradient`
- `SpGradientFillMirror` -> `CubxGradientFillMirror`
- `SpGradientFillMirrorTop` -> `CubxGradientFillMirrorTop`
- `SpGradientFillGlass` -> `CubxGradientFillGlass`
- `SpDrawArrow` -> `CubxDrawArrow`
- `SpDrawDropMark` -> `CubxDrawDropMark`
- `SpDrawFocusRect` -> `CubxDrawFocusRect`
- `SpDrawGlyphPattern` -> `CubxDrawGlyphPattern`
- `SpDrawXPButton` -> `CubxDrawXPButton`
- `SpDrawXPCheckBoxGlyph` -> `CubxDrawXPCheckBoxGlyph`
- `SpDrawXPRadioButtonGlyph` -> `CubxDrawXPRadioButtonGlyph`
- `SpDrawXPEditFrame` (x2) -> `CubxDrawXPEditFrame`
- `SpDrawXPGrip` -> `CubxDrawXPGrip`
- `SpDrawXPHeader` -> dropped (XP-era drawing; LCL canvas painting)
- `SpDrawXPListItemBackground` -> `CubxDrawXPListItemBackground`
- `SpPaintSkinBackground` -> `CubxPaintSkinBackground`
- `SpPaintSkinBorders` -> `CubxPaintSkinBorders`
- `SpIsWinVistaOrUp` -> `CubxIsWinVistaOrUp`
- `SpIsWin10OrUp` -> `CubxIsWin10OrUp`
- `SpPPIScale` -> `CubxPPIScale`
- `SpDPIResizeBitmap` -> `CubxDPIResizeBitmap`

### SpTBXTabs

- `SpGetNextTabItemViewer` -> `CubxGetNextTabItemViewer`
- `SpDrawXPTab` -> `CubxDrawXPTab`
- `SpDrawXPTabControlBackground` -> `CubxDrawXPTabControlBackground`

## Const / resourcestring map

Interface-section consts, resourcestrings and vars, grouped by
reference unit. The port has no resourcestring precedent: strings
become plain consts or inline literals (own wording where the
reference text was reference-specific). `same` = the port keeps
the name; `re-expressed` = folded into code or renamed. Unit-local
`CUBX_*` consts are new port content (not mapped).

### TB2Anim

- `WM_TB2K_ANIMATIONENDED` (const) -> re-expressed

### TB2Common

- `PopupMenuWindowNCSize` (const) -> re-expressed
- `DT_HIDEPREFIX` (const) -> same

### TB2Consts

- `STBToolbarIndexOutOfBounds` (resourcestring) -> re-expressed
- `STBToolbarItemReinserted` (resourcestring) -> re-expressed
- `STBToolbarItemParentInvalid` (resourcestring) -> re-expressed
- `STBViewerNotFound` (resourcestring) -> re-expressed

### TB2ExtItems

- `EditItemDefaultEditOptions` (const) -> `CubxEditItemDefaultEditOptions`
- `EditItemDefaultEditWidth` (const) -> `CubxEditItemDefaultEditWidth`

### TB2Item

- `tbMenuBkColor` (const) -> `CubxMenuBkColor`
- `tbMenuTextColor` (const) -> `CubxMenuTextColor`
- `WM_TB2K_CLICKITEM` (const) -> `CUBX_WM_CLICKITEM`
- `ToolbarFont` (var) -> `CubxToolbarFont`

### TB2Toolbar

- `tbChevronSize` (const) -> `CUBX_TB_CHEVRON_SIZE`

### SpTBXColorPickerForm

- `crSpTBXEyeDropper` (const) -> re-expressed (closest standard
    cursor selected at the use site; no port const)
- `SSpTBXColorPicker` (resourcestring) -> `CubxColorPicker`
- `SSpTBXClickAndDrag` (resourcestring) -> `CubxClickAndDrag`

### SpTBXControls

- `ConstStatesCount` (const) -> `CubxStatesCount`
- `ConstInitRepeatPause` (const) -> `CubxInitRepeatPause`
- `ConstRepeatPause` (const) -> `CubxRepeatPause`
- `CM_SPGROUPINDEXUPDATE` (const) -> `CM_CUBXGROUPINDEXUPDATE`
- `CM_SPTBXCONTROLSINVALIDATE` (const) -> `CM_CUBXCONTROLSINVALIDATE`

### SpTBXCustomizerForm

- `SSpTBXCustomizerFormChangeShortcut` (resourcestring) -> re-expressed
- `SSpTBXCustomizerFormChangeShortcutTitle` (resourcestring) -> re-expressed
- `SSpTBXCustomizerFormSeparator` (resourcestring) -> re-expressed
- `SSpTBXCustomizerFormBlankSeparator` (resourcestring) -> re-expressed

### SpTBXDkPanels

- `CM_SPCHANGESCALE` (const) -> dropped (LCL has no VCL
    scaling-message pair; scaling is driven by CubxDpi)

### SpTBXEditors

- `CM_SPFONTCHANGED` (const) -> dropped (port uses LCL
    CM_FONTCHANGED directly; the unused CM_CUBXFONTCHANGED was removed)

### SpTBXFormPopupMenu

- `WM_SPTBX_POPUPINVALIDATE` (const) -> `WM_CUBXPOPUPINVALIDATE`
- `WM_SPTBX_POPUPROLLUP` (const) -> `WM_CUBXPOPUPROLLUP`
- `ActiveFormPopupMenu` (var) -> `CubxActiveFormPopupMenu`

### SpTBXItem

- `C_SpTBXRadioGroupIndex` (const) -> `CubxRadioGroupIndex`
- `CM_SPPOPUPCLOSE` (const) -> `CM_CUBXPOPUPCLOSE`
- `rvDPI` (const) -> same (`rvDPI` exists in CubxCustomizer,
    CubxToolbar and CubxToolWindow)
- `rvSpTBXDisplayMode` (const) -> re-expressed (runtime state; no port
    constant)
- `CPDefaultCols` (const) -> `CubxCPDefaultCols`
- `CPDefaultRows` (const) -> `CubxCPDefaultRows`
- `SmCaptionFont` (var) -> re-expressed (system font queried inline)
- `SpStockHintBitmap` (var) -> `CubxStockHintBitmap`
- `MDIButtonsImgList` (var) -> `CubxMDIButtonsImgList`
- `SpTBXHintWindowClass` (var) -> `CubxHintWindowClass`
- `crSpTBXNewHandPoint` (const) -> re-expressed (standard hand cursor
    used; no port const)
- `crSpTBXCustomization` (const) -> re-expressed (standard cursor
    chosen at the use site; no port const)
- `crSpTBXCustomizationCancel` (const) -> re-expressed (standard
    cursor chosen at the use site; no port const)

### SpTBXPageScroller

- `HTSCROLLPREV` (const) -> same
- `HTSCROLLNEXT` (const) -> same

### SpTBXSkins

- `SSpTBXColorNone` (resourcestring) -> `CubxColorNone`
- `SSpTBXColorDefault` (resourcestring) -> `CubxColorDefault`
- `WM_SPSKINCHANGE` (const) -> `WM_CUBXSKINCHANGE`
- `SpDefaultBorderSize` (const) -> `CubxDefaultBorderSize`
- `SpTBXSkinMultiStateComponents` (const) -> re-expressed (replaced by
    the TCubxSkinComponentsIdentEntry state ranges)
- `StockBitmap` (var) -> re-expressed (no global stock bitmap)
- `SpPrintWindow` (var) -> dropped (print support not ported)

### SpTBXTabs

- `C_SpTBXTabGroupIndex` (const) -> `CubxTabGroupIndex`
- `WM_INVALIDATETABBACKGROUND` (const) -> `WM_CUBXINVALIDATETABBACKGROUND`

## Enum values

Enum values keep the reference names (content mirror). One entry
per enum type; a missing value means the enum was reshaped or
dropped (see the type map / unit notes).

- `TTBAnimationDirection`: 4 values, 0 preserved (missing: `tbadLeft`,
  `tbadRight`, `tbadDown`, `tbadUp`)
- `TTBDockBoundLinesValues`: 4 values, all preserved
- `TTBDockPosition`: 4 values, all preserved
- `TTBDockType`: 4 values, all preserved
- `TTBToolWindowNCRedrawWhatElement`: 3 values, all preserved
- `TTBDragHandleStyle`: 3 values, all preserved
- `TTBDockMode`: 3 values, all preserved
- `TTBFloatingMode`: 2 values, all preserved
- `TTBSizeHandle`: 8 values, all preserved
- `TTBDockableWindowStyles`: 2 values, all preserved
- `TTBShrinkMode`: 3 values, all preserved
- `TTBEditItemOption`: 1 values, all preserved
- `THookProcCode`: 5 values, all preserved
- `TTBDoneAction`: 5 values, all preserved
- `TTBItemChangedAction`: 10 values, all preserved
- `TTBItemDisplayMode`: 4 values, all preserved
- `TTBItemOption`: 10 values, all preserved
- `TTBItemStyle`: 13 values, all preserved
- `TTBPopupAlignment`: 3 values, all preserved
- `TTBViewOrientation`: 3 values, all preserved
- `TTBEnterToolbarLoopOptions`: 3 values, all preserved
- `TTBViewState`: 8 values, all preserved
- `TTBViewStyle`: 3 values, all preserved
- `TTBViewTimerID`: 4 values, all preserved
- `TTBChevronPriorityForNewItems`: 2 values, all preserved
- `TSpTBXPanelBorder`: 7 values, all preserved
- `TSpTBXProgressCaption`: 4 values, all preserved
- `TSpTBXTickMark`: 4 values, all preserved
- `TSpTBXDockPosition`: 5 values, all preserved
- `TSpTBXDPResizeType`: 4 values, all preserved
- `TSpTBXSpinType`: 3 values, all preserved
- `TSpTBXColorListBoxStyle`: 7 values, all preserved
- `TSpTBXFontPitch`: 2 values, all preserved
- `TSpTBXFontType`: 3 values, all preserved
- `TSpTBXPopupAnimationType`: 3 values, all preserved
- `TSpTBXPopupBorderStyleType`: 4 values, all preserved
- `TSpTBXPaintStage`: 2 values, all preserved
- `TSpTBXToolbarDisplayMode`: 4 values, all preserved
- `TSpTBXToolbarState`: 3 values, all preserved
- `TSpBorderIcon`: 4 values, 0 preserved (missing: `briSystemMenu`,
  `briMinimize`, `briMaximize`, `briClose`)
- `TTextWrapping`: 4 values, all preserved
- `TSpTBXSearchItemViewerType`: 3 values, all preserved
- `TSpTBXPageScrollerOrientation`: 2 values, all preserved
- `TSpTBXPageScrollerButtons`: 2 values, all preserved
- `TSpTBXPageScrollerButtonType`: 4 values, all preserved
- `TSpTBXSkinType`: 4 values, all preserved
- `TSpTBXSkinComponentsType`: 33 values, all preserved
- `TSpTBXSkinStatesType`: 6 values, all preserved
- `TSpTBXSkinPartsType`: 3 values, 0 preserved (missing: `sknpBody`,
  `sknpBorders`, `sknpText`)
- `TSpTextRotationAngle`: 3 values, all preserved
- `TSpGlyphLayout`: 2 values, all preserved
- `TSpGlowDirection`: 4 values, all preserved
- `TSpTBXGlyphPattern`: 10 values, all preserved
- `TSpTBXComboPart`: 4 values, all preserved
- `TSpTBXColorTextType`: 3 values, all preserved
- `TSpTBXTabPosition`: 2 values, all preserved
- `TSpTBXTabCloseButton`: 4 values, all preserved

## Member inventory

Public + published members of every mapped class, checked by name
against the port tree. Members keep reference names, so coverage
should be complete; exceptions are listed inline.

- `TTBDock` -> `TCubxDock`: 32/32 members preserved
- `TTBFloatingWindowParent` -> `TCubxFloatingWindowParent`: 1/1 members preserved
- `TTBBackground` -> `TCubxBackground`: 5/5 members preserved
- `TTBEditAction` -> `TCubxEditAction`: 6/6 members preserved
- `TTBVisibilityToggleItem` -> `TCubxVisibilityToggleItem`: 17/17 members
  preserved
- `TTBItem` -> `TCubxItem`: 19/20 members preserved (missing: `ImageName`)
- `TTBGroupItem` -> `TCubxGroupItem`: 5/5 members preserved
- `TTBSubmenuItem` -> `TCubxSubmenuItem`: 24/25 members preserved (missing:
  `ImageName`)
- `TTBSeparatorItem` -> `TCubxSeparatorItem`: 4/4 members preserved
- `TTBControlItem` -> `TCubxControlItem`: 4/4 members preserved
- `TTBPopupView` -> `TCubxPopupView`: 1/1 members preserved
- `TTBItemContainer` -> `TCubxItemContainer`: 4/4 members preserved
- `TTBPopupMenu` -> `TCubxPopupMenu`: 10/10 members preserved
- `TTBCustomImageList` -> `TCubxCustomImageList`: 3/3 members preserved
- `TTBImageList` -> `TCubxImageList`: 5/5 members preserved
- `TTBMRUList` -> `TCubxMRUList`: 15/15 members preserved
- `TTBMRUListItem` -> `TCubxMRUListItem`: 2/2 members preserved
- `TTBToolWindow` -> `TCubxToolWindow`: 56/56 members preserved
- `TTBToolbarView` -> `TCubxToolbarView`: 3/3 members preserved
- `TTBToolbar` -> `TCubxToolbar`: 62/62 members preserved
- `TSpTBXColorEditPopupMenu` -> `TCubxColorEditPopupMenu`: 1/1 members preserved
- `TSpTBXColorPickerForm` -> `TCubxColorPickerForm`: 20/24 members preserved
  (missing: `FormCreate`, `SpTBXTabControl1ActiveTabChange`,
  `SpTBXColorListBox1Click`, `SpTBXPanel1DrawBackground`)
- `TSpTBXCustomPanel` -> `TCubxCustomPanel`: 4/4 members preserved
- `TSpTBXPanel` -> `TCubxPanel`: 54/55 members preserved (missing: `Padding`)
- `TSpTBXCustomGroupBox` -> `TCubxCustomGroupBox`: 1/1 members preserved
- `TSpTBXGroupBox` -> `TCubxGroupBox`: 48/49 members preserved (missing:
  `Padding`)
- `TSpTBXCustomLabel` -> `TCubxCustomLabel`: 2/2 members preserved
- `TSpTBXLabel` -> `TCubxLabel`: 50/51 members preserved (missing: `ImageName`)
- `TSpTBXButtonControl` -> `TCubxButtonControl`: 2/2 members preserved
- `TSpTBXCustomCheckButton` -> `TCubxCustomCheckButton`: 2/2 members preserved
- `TSpTBXCustomCheckBox` -> `TCubxCustomCheckBox`: 3/3 members preserved
- `TSpTBXCheckBox` -> `TCubxCheckBox`: 47/47 members preserved
- `TSpTBXCustomRadioButton` -> `TCubxCustomRadioButton`: 3/3 members preserved
- `TSpTBXRadioButton` -> `TCubxRadioButton`: 46/46 members preserved
- `TSpTBXCustomRadioGroup` -> `TCubxCustomRadioGroup`: 6/6 members preserved
- `TSpTBXRadioGroup` -> `TCubxRadioGroup`: 49/49 members preserved
- `TSpTBXCustomButton` -> `TCubxCustomButton`: 6/6 members preserved
- `TSpTBXButton` -> `TCubxButton`: 59/60 members preserved (missing: `ImageName`)
- `TSpTBXCustomSpeedButton` -> `TCubxCustomSpeedButton`: 3/3 members preserved
- `TSpTBXSpeedButton` -> `TCubxSpeedButton`: 57/58 members preserved (missing:
  `ImageName`)
- `TSpTBXCustomProgressBar` -> `TCubxCustomProgressBar`: 2/2 members preserved
- `TSpTBXProgressBar` -> `TCubxProgressBar`: 42/42 members preserved
- `TSpTBXTrackBar` -> `TCubxTrackBar`: 12/12 members preserved
- `TSpTBXMenuBarShortcuts` -> `TCubxMenuBarShortcuts`: 1/1 members preserved
- `TSpTBXCustomCustomizeForm` -> `TCubxCustomCustomizeForm`: 4/4 members
  preserved
- `TSpTBXCustomizeForm` -> `TCubxCustomizeForm`: 19/20 members preserved
  (missing: `FormCreate`)
- `TSpTBXAluminumSkin` -> `TCubxAluminumSkin`: 6/6 members preserved
- `TSpTBXAthenSkin` -> `TCubxAthenSkin`: 1/1 members preserved
- `TSpTBXDreamSkin` -> `TCubxDreamSkin`: 1/1 members preserved
- `TSpTBXEosSkin` -> `TCubxEosSkin`: 1/1 members preserved
- `TSpTBXHumanSkin` -> `TCubxHumanSkin`: 2/2 members preserved
- `TSpTBXLeopardSkin` -> `TCubxLeopardSkin`: 2/2 members preserved
- `TSpTBXXitoSkin` -> `TCubxXitoSkin`: 1/1 members preserved
- `TSpTBXOfficeXPSkin` -> `TCubxOfficeXPSkin`: 1/1 members preserved
- `TSpTBXOffice2003Skin` -> `TCubxOffice2003Skin`: 1/1 members preserved
- `TSpTBXOffice2007Skin` -> `TCubxOffice2007Skin`: 1/1 members preserved
- `TSpTBXCustomMultiDock` -> `TCubxCustomMultiDock`: 12/12 members preserved
- `TSpTBXDockablePanelButtonOptions` -> `TCubxDockablePanelButtonOptions`: 4/4
  members preserved
- `TSpTBXDockablePanelToolbar` -> `TCubxDockablePanelToolbar`: 2/2 members
  preserved
- `TSpTBXDockablePanel` -> `TCubxDockablePanel`: 50/50 members preserved
- `TSpTBXSplitter` -> `TCubxSplitter`: 20/20 members preserved
- `TSpTBXEditButton` -> `TCubxEditButton`: 2/2 members preserved
- `TSpTBXSpinButton` -> `TCubxSpinButton`: 4/4 members preserved
- `TSpTBXUnicodeEdit` -> `TCubxUnicodeEdit`: 3/3 members preserved
- `TSpTBXEdit` -> `TCubxEdit`: 6/6 members preserved
- `TSpTBXCustomButtonEdit` -> `TCubxCustomButtonEdit`: 2/2 members preserved
- `TSpTBXButtonEdit` -> `TCubxButtonEdit`: 1/1 members preserved
- `TSpTBXSpinEditOptions` -> `TCubxSpinEditOptions`: 14/14 members preserved
- `TSpTBXSpinEdit` -> `TCubxSpinEdit`: 11/11 members preserved
- `TSpTBXComboBox` -> `TCubxComboBox`: 12/13 members preserved (missing:
  `AutoDropDownWidth`)
- `TSpTBXListBox` -> `TCubxListBox`: 8/8 members preserved
- `TSpTBXCheckListBox` -> `TCubxCheckListBox`: 8/8 members preserved
- `TSpTBXEditItem` -> `TCubxSkinEditItem`: 39/40 members preserved (missing:
  `ImageName`)
- `TSpTBXSpinEditItem` -> `TCubxSkinSpinEditItem`: 7/7 members preserved
- `TSpTBXColorEditButton` -> `TCubxColorEditButton`: 1/1 members preserved
- `TSpTBXColorEdit` -> `TCubxColorEdit`: 7/7 members preserved
- `TSpTBXFontComboBoxPreview` -> `TCubxFontComboBoxPreview`: 3/3 members
  preserved
- `TSpTBXFontComboBox` -> `TCubxFontComboBox`: 14/15 members preserved (missing:
  `AutoDropDownWidth`)
- `TSpTBXColorListBox` -> `TCubxColorListBox`: 8/8 members preserved
- `TSpTBXPopupSizeGrip` -> `TCubxPopupSizeGrip`: 5/5 members preserved
- `TSpTBXWrapperPopupForm` -> `TCubxWrapperPopupForm`: 7/7 members preserved
- `TSpTBXFontSettings` -> `TCubxFontSettings`: 7/7 members preserved
- `TSpTBXCustomDragObject` -> `TCubxCustomDragObject`: 5/5 members preserved
- `TSpTBXItemViewer` -> `TCubxSkinItemViewer`: 2/2 members preserved
- `TSpTBXItem` -> `TCubxSkinItem`: 32/33 members preserved (missing: `ImageName`)
- `TSpTBXRootItem` -> `TCubxSkinRootItem`: 2/2 members preserved
- `TSpTBXSubmenuItem` -> `TCubxSkinSubmenuItem`: 10/10 members preserved
- `TSpTBXColorItem` -> `TCubxSkinColorItem`: 31/31 members preserved
- `TSpTBXCustomLabelItem` -> `TCubxSkinCustomLabelItem`: 1/1 members preserved
- `TSpTBXLabelItem` -> `TCubxSkinLabelItem`: 23/24 members preserved (missing:
  `ImageName`)
- `TSpTBXRightAlignSpacerItem` -> `TCubxSkinRightAlignSpacerItem`: 15/16 members
  preserved (missing: `ImageName`)
- `TSpTBXRadioGroupItem` -> `TCubxRadioGroupItem`: 8/8 members preserved
- `TSpTBXSkinGroupItem` -> `TCubxSkinGroupItem`: 4/4 members preserved
- `TSpTBXSystemMenuItem` -> `TCubxSkinSystemMenuItem`: 4/4 members preserved
- `TSpTBXCustomToolPalette` -> `TCubxSkinCustomToolPalette`: 1/1 members
  preserved
- `TSpTBXToolPalette` -> `TCubxToolPalette`: 11/11 members preserved
- `TSpTBXToolViewer` -> `TCubxSkinToolViewer`: 2/2 members preserved
- `TSpTBXColorPalette` -> `TCubxSkinColorPalette`: 15/15 members preserved
- `TSpTBXItemCache` -> `TCubxItemCache`: 8/8 members preserved
- `TSpTBXItemCacheCollection` -> `TCubxItemCacheCollection`: 3/3 members
  preserved
- `TSpTBXDock` -> `TCubxSkinDock`: 5/5 members preserved
- `TSpTBXToolbarView` -> `TCubxSkinToolbarView`: 5/5 members preserved
- `TSpTBXCustomToolWindow` -> `TCubxSkinCustomToolWindow`: 9/9 members preserved
- `TSpTBXToolWindow` -> `TCubxSkinToolWindow`: 55/55 members preserved
- `TSpTBXFloatingWindowParent` -> `TCubxSkinFloatingWindowParent`: 3/3 members
  preserved
- `TSpTBXPopupWindow` -> `TCubxSkinPopupWindow`: 3/3 members preserved
- `TSpTBXChevronItem` -> `TCubxSkinChevronItem`: 1/1 members preserved
- `TSpTBXChevronItemViewer` -> `TCubxSkinChevronItemViewer`: 1/1 members
  preserved
- `TSpTBXCustomContainer` -> `TCubxSkinCustomContainer`: 4/4 members preserved
- `TSpTBXCompoundItemsControl` -> `TCubxSkinCompoundItemsControl`: 5/5 members
  preserved
- `TSpTBXCompoundBar` -> `TCubxSkinCompoundBar`: 1/1 members preserved
- `TSpTBXButtonOptions` -> `TCubxSkinButtonOptions`: 20/20 members preserved
- `TSpTBXCustomStatusBar` -> `TCubxSkinCustomStatusBar`: 2/2 members preserved
- `TSpTBXStatusBar` -> `TCubxSkinStatusBar`: 30/30 members preserved
- `TSpTBXTitleBarButtonOptions` -> `TCubxSkinTitleBarButtonOptions`: 3/3 members
  preserved
- `TSpTBXTitleBar` -> `TCubxSkinTitleBar`: 44/44 members preserved
- `TBitmapHint` -> `TCubxBitmapHint`: 3/3 members preserved
- `TSpTBXMRUListItem` -> `TCubxSkinMRUListItem`: 12/12 members preserved
- `TSpTBXMRUItem` -> `TCubxSkinMRUItem`: 1/1 members preserved
- `TSpTBXCustomPageScroller` -> `TCubxCustomPageScroller`: 7/7 members preserved
- `TSpTBXPageScroller` -> `TCubxPageScroller`: 50/52 members preserved (missing:
  `Ctl3D`, `ParentCtl3D`)
- `TSpTBXImageIndexEditor` -> `TCubxImageIndexEditor`: 6/6 members preserved
- `TSpTBXSkinOptionEntry` -> `TCubxSkinOptionEntry`: 13/13 members preserved
- `TSpTBXSkinOptionCategory` -> `TCubxSkinOptionCategory`: 9/9 members preserved
- `TSpTBXSkinOptions` -> `TCubxSkinOptions`: 34/34 members preserved
- `TSpTBXSkinSwitcher` -> `TCubxSkinSwitcher`: 4/4 members preserved
- `TSpTBXTabItemDragObject` -> `TCubxTabItemDragObject`: 1/1 members preserved
- `TSpTBXTabItem` -> `TCubxTabItem`: 35/36 members preserved (missing:
  `ImageName`)
- `TSpTBXTabItemViewer` -> `TCubxTabItemViewer`: 4/4 members preserved
- `TSpTBXTabToolbarView` -> `TCubxTabToolbarView`: 2/2 members preserved
- `TSpTBXTabSet` -> `TCubxTabSet`: 56/56 members preserved
- `TSpTBXTabControl` -> `TCubxTabControl`: 54/54 members preserved

## Dropped / reshaped surface (summary)

The inline `dropped` / `re-expressed` markers above are authoritative
per identifier; this section collects the cross-cutting gaps so the
non-100 % areas are explicit.

### Dropped / reshaped enum values

| Reference enum | Disposition | Reason / replacement |
|---|---|---|
| `TTBAnimationDirection` | dropped (4/4 values: `tbadLeft`, `tbadRight`, `tbadDown`, `tbadUp`) | animation surface dropped in the LCL-only port; no replacement helper or enum counterpart exists |
| `TSpBorderIcon` | dropped (4/4 values: `briSystemMenu`, `briMinimize`, `briMaximize`, `briClose`) | port uses LCL `TBorderIcon` / `BorderIcons` directly |
| `TSpTBXSkinPartsType` | dropped (3/3 values: `sknpBody`, `sknpBorders`, `sknpText`) | reshaped into `TCubxSkinOptionCategory` fields `Body`, `Borders`, `TextColor`; enum had no reference callers |

### Dropped members (inventory exceptions)

| Missing member | Classes | Reason / replacement |
|---|---|---|
| `ImageName` | `TCubxItem`, `TCubxSubmenuItem`, `TCubxLabel`, `TCubxButton`, `TCubxSpeedButton`, `TCubxSkinEditItem`, `TCubxSkinItem`, `TCubxSkinLabelItem`, `TCubxSkinRightAlignSpacerItem`, `TCubxTabItem` | LCL image lists expose no named-image API; `ImageIndex` and the image-list properties remain |
| `Padding` | `TCubxPanel`, `TCubxGroupBox` | LCL has no such published member |
| `AutoDropDownWidth` | `TCubxComboBox`, `TCubxFontComboBox` | pre-Delphi-11 compatibility property; replaced by helper `CubxCalcMaxDropDownWidth` (no automatic call site) |
| `Ctl3D`, `ParentCtl3D` | `TCubxPageScroller` | VCL-only properties; no LCL equivalent |
| `StyleName` | control classes that published it | VCL styles dropped; no LCL equivalent |
| `IsItemHeightStored` | list/combo controls | no LCL streaming hook |
| `OnCanResize` | control publications | LCL has no such property; `TCubxCanResizeEvent` is kept for API parity |
| `FormCreate` | `TCubxColorPickerForm`, `TCubxCustomizeForm` | LCL forms are rebuilt in code; create-handler bodies are folded into constructors |
| `SpTBXTabControl1ActiveTabChange`, `SpTBXColorListBox1Click`, `SpTBXPanel1DrawBackground` | `TCubxColorPickerForm` | form-internal DFM handler names; rebuilt form uses equivalent explicit wiring |

All other reference public/published members listed in the member
inventory above are present on the mapped Cubx class under the same
name.

### Dropped / re-expressed constants and vars

Entries in the Const / resourcestring map marked `re-expressed` have
no same-name port symbol: they are folded into code, replaced by a
named Cubx symbol where one is listed, or intentionally dropped
(`CM_SPCHANGESCALE`, `CM_SPFONTCHANGED`, `crSpTBX*` cursor constants,
`SmCaptionFont`, `SpTBXSkinMultiStateComponents`, `StockBitmap`,
`SpPrintWindow`, and the inline resource strings). No sound or
display API depends on those old constant names.

## Port-only public API (no reference counterpart)

These identifiers are port additions or re-expressed reference
content and have no mapped reference symbol. They are public because
the implementation units need them or expose them for callers; they
are not part of the scripted reference rename surface.

### CubxDpi (new unit, PLAN 5.3)

- `TCubxDpiRescaleEvent`
- `CubxSetProcessDpiAwareness`, `CubxIsProcessDpiAware`,
  `CubxGetMonitorDPI`, `CubxGetScreenDPI`, `CubxScaleDPI`,
  `CubxScaleDPIForWindow`, `CubxGetControlDPI`, `CubxApplyDpiToControl`,
  `CubxScaleSize`
- `CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2`,
  `CUBX_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE`, `CUBX_BASE_DPI`

### CubxCommon (new/merged helpers)

- `CubxDrawSeparatorLine`, `CubxPoint`, `CubxRect`

### Other units

- `CubxColorPickerForm`: `CubxColorPicker`, `CubxClickAndDrag`
  (re-expressed reference strings)
- `CubxControls`: `CubxStatesCount`, `CubxInitRepeatPause`,
  `CubxRepeatPause`, `CM_CUBXGROUPINDEXUPDATE`,
  `CM_CUBXCONTROLSINVALIDATE`
- `CubxCustomizerForm`: `TCubxHotKey` (synthesized LCL hot-key control)
- `CubxDock`: `ECubxDockError`, `CUBX_HT_CUBXDOCK_BORDER`,
  `CUBX_HT_CUBXDOCK_CLOSE`, `CUBX_HT_CUBXDOCK_CAPTION`
- `CubxDockPanels`: `CubxDockPanelIniLoadPositions` (two overloads),
  `CubxDockPanelIniSavePositions` (two overloads)
- `CubxEditors`: `tcrSetProperty`, `tcrEditControl`
  (reference change-reason constants)
- `CubxExtItems`: `CubxEditItemDefaultEditOptions`,
  `CubxEditItemDefaultEditWidth`
- `CubxFormPopupMenu`: `TCubxAnimateWindowProc`, `CubxAnimateWindowProc`,
  `WM_CUBXPOPUPINVALIDATE`, `WM_CUBXPOPUPROLLUP`,
  `CubxActiveFormPopupMenu`
- `CubxItem`: `ECubxItemError`, `ICubxPopupWindow`, `ICubxItems`,
  `CubxGetDitherBitmap`, `CubxMenuBkColor`, `CubxMenuTextColor`,
  `CUBX_WM_CLICKITEM`, `CubxToolbarFont`
- `CubxMDIMRU`: `CUBX_MRULIST_ITEM_DEF_CAPTION`
- `CubxSkinItems`: `CubxRadioGroupIndex`, `CM_CUBXPOPUPCLOSE`,
  `CM_CUBXTITLEBARACTIVATE`, `CubxCPDefaultCols`,
  `CubxCPDefaultRows`, `CubxMDIButtonsImgList`,
  `CubxStockHintBitmap`, `CubxHintWindowClass`
- `CubxSkins`: `CubxGradientFill`, `CubxGradientFill9Pixels`,
  `CubxThemedGetSystemColor`, `WM_CUBXSKINCHANGE`,
  `CubxDefaultBorderSize`, `CubxColorNone`, `CubxColorDefault`
- `CubxTabs`: `CubxTabGroupIndex`, `WM_CUBXINVALIDATETABBACKGROUND`
- `CubxToolbar`: `TCubxShortCutEvent`, `TCubxAnchoredControlSize`,
  `CUBX_TB_CHEVRON_SIZE`
- `CubxToolWindow`: `ICubxPopupMenu`

## Exceptions & notes

- **Animation (TB2Anim -> dropped)** - the reference animates windows via
  timed messages; the LCL-only port ships no animation helper - the reference
  animation routines, the direction enum and the end-message constant are
  dropped (form popups appear immediately unless the application assigns the
  `CubxAnimateWindowProc` hook).
- **Skin prefix semantics** - the TCubxSkin prefix marks the skin-painted family
  (skin items, skin toolbar/dock/title classes). Classes whose reference base is
  not skin-based keep the plain prefix - e.g. TCubxRadioGroupItem (reference base
  TTBGroupItem, a TB2K class) and TCubxToolPalette.
- **TImageIndex** - the reference re-declares an Integer alias; the port uses the
  framework's own TImageIndex (ImgList surface) and does not re-declare the
  alias. TypeInfo(TImageIndex) registration in CubxReg targets the framework
  type.
- **TCubxDpResizeType casing** - the port writes the resize-type enum name in
  plain PascalCase (Dp, not DP); the enum VALUES keep the reference names
  (dprtManualResize etc.).
- **TWincontrol (reference spelling)** - used in SpTBXTabs.pas but declared in
  neither reference tree; the port uses the framework type TWinControl -
  framework types are not mirrored, member names are.
- **Resourcestrings** - the port has no resourcestring precedent; the reference
  strings become plain consts or inline literals, re-expressed in the port's own
  words where the reference text was reference-specific.
- **TTBCustomItem -> TCubxItem** - semantic rename: the port drops the Custom
  infix from the base item class (and the ActionLink family); other TTBCustom*
  classes keep the full suffix (TCubxCustomToolbar etc.).
- **Registration editors** - both reference registration units converge on one
  port editor (TCubxImageIndexEditor in CubxReg); the reference item/image-name
  design editors are Delphi machinery - the port ships best-effort editors only
  (item 10).
- **Access classes** - the port declares per-class access classes as
  implementation-local helpers (the FPC cross-unit protected-access pattern);
  they map by the prefix rule or the curated table and are not public API.
- **FPC natives** - a few reference helpers duplicate FPC/LCL natives
  (FreeAndNil, RaiseLastOSError, Max, Min, virtual image lists, DoubleBuffered);
  the port uses the natives and does not re-declare them.
- **Many-to-one merges** - the two reference trees converge on some port names.
  TCubxItem: the reference base item (TTBCustomItem) and concrete item (TTBItem)
  collapsed into one TCubxItem (concrete usage flows through the skin item
  family). TCubxImageList: the port declares one class per lineage - CubxItem
  (TB2K, derived from TCubxCustomImageList) and CubxImageList (SpTBX,
  standalone); the two units are independent. The dock-position enums split
  instead: TTBDockPosition (dp* values) maps to TCubxDockPosition,
  TSpTBXDockPosition (dpx* values) maps to TCubxDockPanelPosition.
- **Member drops (inventory exceptions)** - the member inventory lists reference
  public/published members with no same-name port counterpart. They are
  documented drops, not oversights: VCL/Delphi artifacts with no LCL equivalent
  (FormCreate, Ctl3D, ParentCtl3D, StyleName, IsItemHeightStored); the image-name
  machinery (LCL image lists have no name API - ImageName drops); Padding and
  OnCanResize (LCL has no such members; TCubxCanResizeEvent is kept for API
  parity); AutoDropDownWidth (replaced by CubxCalcMaxDropDownWidth for API
  parity); and form-internal instance-named event handlers (the forms are rebuilt
  under LCL). See "Dropped / reshaped surface" for the grouped table.
- **LCL-only target policy** - Cubx targets Lazarus/LCL only; no VCL or
  Delphi compiler branches are shipped. The port's VCL-only glass-painting
  helper (`IsGlassPainting`) and the unused VCL `CM_BASE`-derived
  `CM_CUBXFONTCHANGED` constant were removed (the reference
  `SpIsGlassPainting` / `CM_SPFONTCHANGED` entries above are dropped).
  `TCubxSkinType.sknDelphiStyle` remains in the public enum for API-shape
  parity but no code path returns it; `GetSkinsAndDelphiStyles` keeps its
  reference name/signature and returns the LCL skins only.
- **Port-only additions** - identifiers without a reference counterpart are
  listed under "Port-only public API"; they are not part of the scripted
  reference rename surface. Items marked unused there are cleanup candidates.
- **Coverage check (2026-12-26)** - every `-> port` mapping in this file
  resolves to a Pascal identifier in `source/`.

