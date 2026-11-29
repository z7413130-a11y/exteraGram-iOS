import AccountContext
import Display
import ExteraSettings
import ItemListUI
import PresentationDataUtils
import SwiftSignalKit

func exteraStylesController(context: AccountContext) -> ViewController {
    let store = ExteraSettingsStore.shared
    let action: (Int, Bool?) -> Void = { id, _ in
        if let style = ExteraSurfaceStyle(rawValue: id) { store.set(style, for: ExteraPreferences.interfaceStyle) }
    }
    let state = combineLatest(context.sharedContext.presentationData, store.changes)
    |> map { presentation, _ -> (ItemListControllerState, (ItemListNodeState, (Int, Bool?) -> Void)) in
        let strings = ExteraStrings(languageCode: presentation.strings.baseLanguageCode)
        let data = ItemListPresentationData(presentation)
        let config = ExteraNavigationAppearance(store: store, previewingBoth: true)
        let selected = store.value(for: ExteraPreferences.interfaceStyle)
        let rows = [SettingsRow(stableId: -1, section: 0, title: "", kind: .preview(.interface(config)), previewAccount: ExteraPreviewAccount(context: context))] +
            ExteraSurfaceStyle.allCases.map { style in
                SettingsRow(stableId: style.rawValue, section: 1, title: style.title(strings), kind: .language(style == selected))
            } +
            [SettingsRow(stableId: 5, section: 2, title: "", kind: .preview(.geometry(ExteraGlobalAppearance(store: store)))),
             SettingsRow(stableId: 6, section: 2, title: strings.text("Applies to supported settings rows, context menus and navigation. The bar, drawer and menus can use their own style. Glass uses iOS blur and highlights.", "Стиль применяется к поддерживаемым строкам настроек, контекстным меню и навигации. Панели и меню могут использовать свой стиль. Стекло использует размытие и блики iOS."), kind: .note)]
        return (ItemListControllerState(presentationData: data, title: .text(strings.text("Interface styles", "Стили интерфейса")),
            leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentation.strings.Common_Back)),
            (ItemListNodeState(presentationData: data, entries: rows, style: .blocks, animateChanges: false), action))
    }
    return ExteraSettingsListController(context: context, state: state)
}

private enum GeometryRow: Int, CaseIterable {
    case corner, buttons, spacing, insets, headers, dividers

    func title(_ strings: ExteraStrings) -> String {
        switch self {
        case .corner: return strings.text("Section corner radius", "Скругление секций")
        case .buttons: return strings.text("Button radius", "Скругление кнопок")
        case .spacing: return strings.text("Section spacing", "Расстояние между секциями")
        case .insets: return strings.text("Side insets", "Боковые отступы")
        case .headers: return strings.text("Separate section header", "Отдельный заголовок секции")
        case .dividers: return strings.text("Dividers", "Разделители")
        }
    }
}

func exteraGeometryController(context: AccountContext) -> ViewController {
    let store = ExteraSettingsStore.shared
    weak var controller: ItemListController?
    let action: (Int, Bool?) -> Void = { id, flag in
        guard let row = GeometryRow(rawValue: id) else { return }
        let strings = ExteraStrings(languageCode: context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode)
        let preview: () -> ExteraLivePreview = { .geometry(ExteraGlobalAppearance(store: store)) }
        func choose<T: Equatable>(_ options: [T], _ key: WritableKeyPath<ExteraGeometry, T>, title: (T) -> String) {
            controller?.push(exteraChoiceController(context: context, title: row.title(strings), selectedIndex: {
                options.firstIndex(of: store.value(for: ExteraPreferences.geometry).normalized[keyPath: key])
            }, titles: options.map(title), preview: preview, select: { index in
                var geometry = store.value(for: ExteraPreferences.geometry).normalized
                geometry[keyPath: key] = options[index]
                store.set(geometry, for: ExteraPreferences.geometry)
            }))
        }
        switch row {
        case .corner:
            let values: [Double] = [0, 8, 12, 16, 20, 24, 28, 32]
            controller?.push(exteraChoiceController(context: context, title: row.title(strings), selectedIndex: {
                guard let radius = ExteraGlobalAppearance(store: store).sectionRadius else { return 0 }
                return values.firstIndex(of: Double(radius)).map { $0 + 1 }
            }, titles: [strings.text("Follow app style", "Как в стиле приложения")] + values.map { String(Int($0)) }, preview: preview, select: { index in
                if index == 0 { store.clear(ExteraPreferences.sectionRadius) }
                else { store.set(values[index - 1], for: ExteraPreferences.sectionRadius) }
            }))
        case .buttons:
            let radii = [0, 6, 10, 14, 18, 22]
            let options = [strings.text("Follow app style", "Как в стиле приложения")] + radii.map(String.init)
            controller?.push(exteraChoiceController(context: context, title: row.title(strings), selectedIndex: {
                let geometry = store.value(for: ExteraPreferences.geometry).normalized
                return geometry.usesCustomButtonRadius ? radii.firstIndex(of: geometry.buttonRadius).map { $0 + 1 } : 0
            }, titles: options, preview: preview, select: { index in
                var geometry = store.value(for: ExteraPreferences.geometry)
                geometry.hasExplicitButtonRadius = index > 0
                geometry.buttonRadius = index == 0 ? ExteraGeometry().buttonRadius : radii[index - 1]
                store.set(geometry, for: ExteraPreferences.geometry)
            }))
        case .spacing: choose([4, 8, 10, 12, 16, 20, 24], \.spacing, title: String.init)
        case .insets: choose([8, 12, 16, 20, 24], \.insets, title: String.init)
        case .dividers: choose(ExteraSectionDivider.allCases, \.dividers, title: { $0.title(strings) })
        case .headers:
            guard let flag else { return }
            var geometry = store.value(for: ExteraPreferences.geometry)
            geometry.sectionHeaders = flag
            store.set(geometry, for: ExteraPreferences.geometry)
        }
    }
    let state = combineLatest(context.sharedContext.presentationData, store.changes)
    |> map { presentation, _ -> (ItemListControllerState, (ItemListNodeState, (Int, Bool?) -> Void)) in
        let strings = ExteraStrings(languageCode: presentation.strings.baseLanguageCode)
        let data = ItemListPresentationData(presentation)
        let config = ExteraNavigationAppearance(store: store, previewingBoth: true)
        let options: [SettingsRow.Kind] = [
            .disclosure(ExteraGlobalAppearance(store: store).sectionRadius.map { String(Int($0)) } ?? strings.text("Follow app style", "Как в стиле приложения")), .disclosure(config.geometry.usesCustomButtonRadius ? String(config.geometry.buttonRadius) : strings.text("Follow app style", "Как в стиле приложения")),
            .disclosure(String(config.geometry.spacing)), .disclosure(String(config.geometry.insets)),
            .toggle(config.geometry.sectionHeaders), .disclosure(config.geometry.dividers.title(strings))
        ]
        let rows = [SettingsRow(stableId: -1, section: 0, title: "", kind: .preview(.geometry(ExteraGlobalAppearance(store: store))))] +
            GeometryRow.allCases.map { row in
                SettingsRow(stableId: row.rawValue, section: 1, title: row.title(strings), kind: options[row.rawValue])
            } +
            [SettingsRow(stableId: 9, section: 2, title: strings.text("The bottom bar and context menus have their own radius settings.", "Скругление нижней панели и контекстных меню настраивается отдельно."), kind: .note)]
        return (ItemListControllerState(presentationData: data, title: .text(strings.text("Interface geometry", "Геометрия интерфейса")),
            leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentation.strings.Common_Back)),
            (ItemListNodeState(presentationData: data, entries: rows, style: .blocks, animateChanges: false), action))
    }
    let result = ExteraSettingsListController(context: context, state: state)
    controller = result
    return result
}
