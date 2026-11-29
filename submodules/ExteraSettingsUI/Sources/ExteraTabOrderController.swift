import AccountContext
import Display
import ExteraSettings
import ItemListUI
import PresentationDataUtils
import SwiftSignalKit
import UIKit

func exteraTabOrderController(context: AccountContext) -> ViewController {
    let store = ExteraSettingsStore.shared
    let action: (Int, Bool?) -> Void = { id, _ in
        if id == 100 { store.set(ExteraTab.allCases, for: ExteraPreferences.rootTabOrder) }
    }
    let state = combineLatest(context.sharedContext.presentationData, store.changes)
    |> map { presentation, _ -> (ItemListControllerState, (ItemListNodeState, (Int, Bool?) -> Void)) in
        let strings = ExteraStrings(languageCode: presentation.strings.baseLanguageCode)
        let data = ItemListPresentationData(presentation)
        let config = ExteraNavigationAppearance(store: store, previewingBoth: true)
        var rows = [
            SettingsRow(stableId: -2, section: 0, title: "", kind: .preview(.interface(config)), previewAccount: ExteraPreviewAccount(context: context)),
            SettingsRow(stableId: -1, section: 0,
                title: strings.text("Hold the handle and drag a tab. Calls and News appear when available.",
                    "Зажми ручку справа и перетащи вкладку. Звонки и новости показываются, когда доступны."),
                kind: .note),
        ]
        rows += config.order.enumerated().compactMap { index, tab in
            ExteraTab.allCases.firstIndex(of: tab).map { id in
                SettingsRow(stableId: id, section: 1, title: tab.title(strings), kind: .reorderTab(tab, position: index))
            }
        }
        rows.append(SettingsRow(stableId: 100, section: 2, title: strings.text("Restore tab order", "Восстановить порядок вкладок"), kind: .action))
        return (ItemListControllerState(presentationData: data, title: .text(strings.text("Tab order", "Порядок вкладок")),
            leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentation.strings.Common_Back)),
            (ItemListNodeState(presentationData: data, entries: rows, style: .blocks, animateChanges: !UIAccessibility.isReduceMotionEnabled), action))
    }
    let controller = ExteraSettingsListController(context: context, state: state)
    controller.reorderingRequiresLongPress = true
    controller.setReorderEntry { (source: Int, destination: Int, rows: [SettingsRow]) -> Signal<Bool, NoError> in
        guard rows.indices.contains(source), case let .reorderTab(tab, _) = rows[source].kind,
              let first = rows.firstIndex(where: { $0.section == 1 }) else { return .single(false) }
        var order = ExteraNavigationAppearance(store: store, previewingBoth: true).order
        guard let oldIndex = order.firstIndex(of: tab) else { return .single(false) }
        let newIndex = min(order.count - 1, max(0, destination - first))
        guard oldIndex != newIndex else { return .single(false) }
        order.remove(at: oldIndex)
        order.insert(tab, at: newIndex)
        store.set(order, for: ExteraPreferences.rootTabOrder)
        return .single(true)
    }
    return controller
}

final class ExteraTabReorderItem: ListViewItem {
    let neighborDescriptor: AnyEquatable = .noNeighborInfluence
    let approximateHeight: CGFloat = 48
    let title: String
    let presentationData: ItemListPresentationData

    init(title: String, presentationData: ItemListPresentationData) {
        self.title = title
        self.presentationData = presentationData
    }

    func nodeConfiguredForParams(async: @escaping (@escaping () -> Void) -> Void, params: ListViewItemLayoutParams, synchronousLoads: Bool, neighbors: ListViewItemNeighbors, completion: @escaping (ListViewItemNode, @escaping () -> (Signal<Void, NoError>?, (ListViewItemApply) -> Void)) -> Void) {
        Queue.mainQueue().async {
            let node = ExteraTabReorderNode()
            node.contentSize = CGSize(width: params.width, height: self.approximateHeight)
            completion(node, { (nil, { _ in node.apply(self, params: params) }) })
        }
    }

    func updateNode(async: @escaping (@escaping () -> Void) -> Void, node: @escaping () -> ListViewItemNode, params: ListViewItemLayoutParams, neighbors: ListViewItemNeighbors, animation: ListViewItemUpdateAnimation, completion: @escaping (ListViewItemNodeLayout, @escaping (ListViewItemApply) -> Void) -> Void) {
        Queue.mainQueue().async {
            completion(ListViewItemNodeLayout(contentSize: CGSize(width: params.width, height: self.approximateHeight), insets: .zero), { _ in
                (node() as? ExteraTabReorderNode)?.apply(self, params: params)
            })
        }
    }
}

private final class ExteraTabReorderNode: ListViewItemNode {
    private let title = UILabel()
    private let fill = UIView()
    private let line = UIView()
    private var handle: ItemListEditableReorderControlNode?

    init() { super.init(layerBacked: false) }

    func apply(_ item: ExteraTabReorderItem, params: ListViewItemLayoutParams) {
        if self.fill.superview == nil {
            self.view.addSubview(self.fill)
            self.fill.addSubview(self.title)
            self.fill.addSubview(self.line)
        }
        let theme = item.presentationData.theme
        let height = item.approximateHeight
        let x = params.leftInset + 16
        let width = max(1, params.width - x - params.rightInset - 16)
        self.fill.frame = CGRect(x: x, y: 0, width: width, height: height)
        self.fill.backgroundColor = theme.list.itemBlocksBackgroundColor
        self.title.text = item.title
        self.title.textColor = theme.list.itemPrimaryTextColor
        self.title.font = .systemFont(ofSize: item.presentationData.fontSize.itemListBaseFontSize)
        self.title.adjustsFontSizeToFitWidth = true
        self.title.minimumScaleFactor = 0.8
        self.title.frame = CGRect(x: 14, y: 0, width: max(1, width - 62), height: height)
        self.line.backgroundColor = theme.list.itemBlocksSeparatorColor
        self.line.frame = CGRect(x: 14, y: height - UIScreenPixel, width: max(1, width - 14), height: UIScreenPixel)
        let (handleWidth, update) = ItemListEditableReorderControlNode.asyncLayout(self.handle)(theme)
        let handle = update(height, false, .immediate)
        if self.handle == nil {
            self.handle = handle
            self.addSubnode(handle)
        }
        handle.frame = CGRect(x: x + width - handleWidth, y: 0, width: handleWidth, height: height)
        self.accessibilityLabel = item.title
        self.isAccessibilityElement = true
    }

    override func isReorderable(at point: CGPoint) -> Bool {
        return self.handle?.frame.insetBy(dx: -4, dy: 0).contains(point) == true
    }
}
