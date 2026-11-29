import AccountContext
import AppBundle
import AsyncDisplayKit
import ContextUI
import Display
import ExteraSettings
import ItemListUI
import PresentationDataUtils
import SwiftSignalKit
import UIKit

private final class ExteraSampleMenuSource: ContextReferenceContentSource {
    private weak var view: UIView?

    init(view: UIView) {
        self.view = view
    }

    func transitionInfo() -> ContextControllerReferenceViewInfo? {
        guard let view = self.view, let window = view.window else { return nil }
        return ContextControllerReferenceViewInfo(referenceView: view, contentAreaInScreenSpace: window.bounds)
    }
}

private func presentSampleContextMenu(context: AccountContext, source: UIView) {
    guard source.window != nil else { return }
    let data = context.sharedContext.currentPresentationData.with { $0 }
    let strings = ExteraStrings(languageCode: data.strings.baseLanguageCode)
    let entries = [
        (strings.text("Reply", "Ответить"), "Reply"),
        (strings.text("Copy", "Копировать"), "Copy"),
        (strings.text("Forward", "Переслать"), "Forward"),
    ].map { title, image in
        ContextMenuItem.action(ContextMenuActionItem(text: title, icon: { theme in
            generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/" + image), color: theme.contextMenu.primaryColor)
        }, action: { _, dismiss in dismiss(.default) }))
    }
    let menu = makeContextController(context: context, presentationData: data,
        source: .reference(ExteraSampleMenuSource(view: source)), items: .single(ContextController.Items(content: .list(entries))))
    context.sharedContext.mainWindow?.present(menu, on: .root)
}

final class ExteraContextMenuPreviewView: UIView {
    private let conversation = ExteraConversationPreviewView(frame: .zero)
    private let surface = ExteraMenuSurface(frame: .zero)
    private let button = UIButton(type: .system)
    private weak var context: AccountContext?

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.conversation.isUserInteractionEnabled = false
        self.conversation.accessibilityElementsHidden = true
        self.addSubview(self.conversation)
        self.addSubview(self.surface)
        self.addSubview(self.button)
        self.button.addAction(UIAction { [weak self] _ in
            guard let self, let context = self.context else { return }
            presentSampleContextMenu(context: context, source: self.button)
        }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { return nil }

    func configure(context: AccountContext, strings: ExteraStrings, appearance: ExteraMenuAppearance, outline: ExteraMenuOutline) {
        self.context = context
        self.conversation.configure(context: context, appearance: .inherited, showReaction: true, sample: .messages)
        let theme = context.sharedContext.currentPresentationData.with { $0.theme }
        self.surface.configure(appearance, outline: outline, base: theme.contextMenu.backgroundColor,
            accent: theme.list.itemAccentColor, dark: theme.overallDarkAppearance)
        self.button.tintColor = theme.list.itemAccentColor
        self.button.setTitle(strings.text("Open context menu", "Открыть контекстное меню"), for: .normal)
        self.button.titleLabel?.numberOfLines = 2
        self.button.titleLabel?.textAlignment = .center
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.conversation.frame = self.bounds
        let buttonFrame = CGRect(x: 12, y: 12, width: max(1, self.bounds.width - 24), height: 52)
        self.surface.frame = buttonFrame
        self.button.frame = buttonFrame
    }
}

final class ExteraMotionPreviewView: UIView {
    private let tabs = ExteraInterfacePreviewView(frame: .zero)
    private let controls = UIStackView()
    private weak var context: AccountContext?
    private var motion: ExteraMotion?
    private var strings = ExteraStrings(languageCode: "en")
    private var pendingReplay: DispatchWorkItem?

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.addSubview(self.tabs)
        self.addSubview(self.controls)
        self.controls.distribution = .fillEqually
        self.controls.spacing = 4
        for target in [ExteraMotionTarget.chatOpen, .back, .tabs, .settings, .menus] {
            let button = UIButton(type: .system)
            button.titleLabel?.font = .preferredFont(forTextStyle: .caption1)
            button.titleLabel?.numberOfLines = 2
            button.titleLabel?.textAlignment = .center
            button.titleLabel?.minimumScaleFactor = 0.75
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.addAction(UIAction { [weak self, weak button] _ in
                guard let self, let context = self.context, let button else { return }
                self.pendingReplay?.cancel()
                switch target {
                case .menus:
                    presentSampleContextMenu(context: context, source: button)
                case .tabs:
                    self.tabs.playNextTab()
                default:
                    self.playNavigation(target: target)
                }
            }, for: .touchUpInside)
            self.controls.addArrangedSubview(button)
        }
    }

    required init?(coder: NSCoder) { return nil }

    func configure(context: AccountContext, motion: ExteraMotion, presentation: ItemListPresentationData, strings: ExteraStrings) {
        let previous = self.motion
        self.context = context
        self.motion = motion
        self.strings = strings
        let titles = [strings.text("Chat", "Чат"), strings.text("Back", "Назад"), strings.text("Tabs", "Вкладки"),
            strings.text("Settings", "Настройки"), strings.text("Menu", "Меню")]
        for (index, item) in self.controls.arrangedSubviews.enumerated() {
            (item as? UIButton)?.setTitle(titles[index], for: .normal)
        }
        self.tabs.configure(config: ExteraNavigationAppearance(previewingBoth: true), data: presentation, strings: strings, account: context)
        if let previous, previous.style != motion.style || previous.speed != motion.speed || previous.springStrength != motion.springStrength {
            self.pendingReplay?.cancel()
            let replay = DispatchWorkItem { [weak self] in
                guard let self, let window = self.window, self.convert(self.bounds, to: window).intersects(window.bounds) else { return }
                if let target = [ExteraMotionTarget.chatOpen, .settings, .back].first(where: { motion.targets.contains($0) }) {
                    self.playNavigation(target: target)
                } else if motion.targets.contains(.tabs) {
                    self.tabs.playNextTab()
                }
            }
            self.pendingReplay = replay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: replay)
        }
    }

    private func playNavigation(target: ExteraMotionTarget) {
        guard let window = self.window, self.convert(self.bounds, to: window).intersects(window.bounds),
              let context = self.context, let motion = self.motion,
              let navigation = context.sharedContext.mainWindow?.viewController as? NavigationController,
              !(navigation.topViewController is ExteraMotionPreviewController) else { return }
        let preview = ExteraMotionPreviewController(context: context, motion: motion, target: target, strings: self.strings)
        navigation.pushViewController(preview, animated: !UIAccessibility.isReduceMotionEnabled, completion: { [weak navigation, weak preview] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak navigation, weak preview] in
                guard let navigation, let preview, navigation.topViewController === preview else { return }
                _ = navigation.popViewController(animated: !UIAccessibility.isReduceMotionEnabled)
            }
        })
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.controls.frame = CGRect(x: 0, y: 0, width: self.bounds.width, height: 44)
        self.tabs.frame = CGRect(x: 0, y: 44, width: self.bounds.width, height: max(1, self.bounds.height - 44))
    }
}

private final class ExteraMotionPreviewController: ViewController {
    private let context: AccountContext
    private let motion: ExteraMotion
    private let target: ExteraMotionTarget
    private let preview = ExteraConversationPreviewView(frame: .zero)

    init(context: AccountContext, motion: ExteraMotion, target: ExteraMotionTarget, strings: ExteraStrings) {
        self.context = context
        self.motion = motion
        self.target = target
        let data = context.sharedContext.currentPresentationData.with { $0 }
        super.init(navigationBarPresentationData: NavigationBarPresentationData(presentationData: data))
        self.title = target.title(strings)
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadDisplayNode() {
        self.displayNode = ASDisplayNode()
        self.displayNode.backgroundColor = self.context.sharedContext.currentPresentationData.with { $0.theme.list.plainBackgroundColor }
        self.displayNode.view.addSubview(self.preview)
        self.preview.configure(context: self.context, appearance: .inherited, showReaction: true)
        self.displayNodeDidLoad()
    }

    override func navigationSlideSpring(for operation: NavigationExpansionOperation) -> NavigationTransitionSpring? {
        let target: ExteraMotionTarget = operation == .push ? (self.target == .settings ? .settings : .chatOpen) : .back
        return self.motion.slideTiming(for: target, interactive: operation == .interactivePop).map {
            NavigationTransitionSpring(duration: $0.duration, bounce: $0.bounce)
        }
    }

    override func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        super.containerLayoutUpdated(layout, transition: transition)
        let top = self.navigationLayout(layout: layout).navigationFrame.maxY
        transition.updateFrame(view: self.preview, frame: CGRect(x: layout.safeInsets.left, y: top,
            width: max(0, layout.size.width - layout.safeInsets.left - layout.safeInsets.right),
            height: max(0, layout.size.height - top - layout.safeInsets.bottom)))
    }
}
