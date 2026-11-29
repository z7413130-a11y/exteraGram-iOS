import Foundation
import UIKit
import Display
import ComponentFlow
import ComponentDisplayAdapters
import TelegramPresentationData
import AccountContext
import ChatListTitleView
import NavigationBarComponent

/// The chat list's title (`ChatListTitleView`: network status, lock, emoji status) as a row-filling
/// `NavigationBarComponent` title. While the stories are collapsed into the title (`sideContentFraction` 1), it
/// slides left to keep clear of the right buttons.
final class ChatListTitleComponent: Component {
    typealias EnvironmentType = NavigationBarTitleEnvironment

    let context: AccountContext
    let theme: PresentationTheme
    let strings: PresentationStrings
    let title: NetworkStatusTitle
    let preferLeading: Bool
    let sideContentFraction: CGFloat
    let openStatusSetup: (UIView) -> Void
    let toggleIsLocked: () -> Void

    init(context: AccountContext, theme: PresentationTheme, strings: PresentationStrings, title: NetworkStatusTitle, preferLeading: Bool, sideContentFraction: CGFloat, openStatusSetup: @escaping (UIView) -> Void, toggleIsLocked: @escaping () -> Void) {
        self.context = context
        self.theme = theme
        self.strings = strings
        self.title = title
        self.preferLeading = preferLeading
        self.sideContentFraction = sideContentFraction
        self.openStatusSetup = openStatusSetup
        self.toggleIsLocked = toggleIsLocked
    }

    static func ==(lhs: ChatListTitleComponent, rhs: ChatListTitleComponent) -> Bool {
        if lhs.context !== rhs.context {
            return false
        }
        if lhs.theme !== rhs.theme {
            return false
        }
        if lhs.strings !== rhs.strings {
            return false
        }
        if lhs.title != rhs.title {
            return false
        }
        if lhs.sideContentFraction != rhs.sideContentFraction || lhs.preferLeading != rhs.preferLeading {
            return false
        }
        return true
    }

    final class View: UIView {
        private(set) var titleView: ChatListTitleView?
        private var component: ChatListTitleComponent?

        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            guard let titleView = self.titleView else {
                return nil
            }
            return titleView.hitTest(self.convert(point, to: titleView), with: event)
        }

        func update(component: ChatListTitleComponent, availableSize: CGSize, state: EmptyComponentState, environment: Environment<NavigationBarTitleEnvironment>, transition: ComponentTransition) -> CGSize {
            self.component = component
            let environment = environment[NavigationBarTitleEnvironment.self].value
            let rightButtonsExtent = environment.rightButtonsExtent
            let bandMinX = environment.leftButtonsExtent + 4
            let bandMaxX = availableSize.width - rightButtonsExtent - 4
            let layoutSize = component.preferLeading
                ? CGSize(width: max(1, bandMaxX - bandMinX), height: availableSize.height)
                : availableSize

            var titleTransition = transition
            let titleView: ChatListTitleView
            if let current = self.titleView {
                titleView = current
            } else {
                titleTransition = .immediate
                titleView = ChatListTitleView(context: component.context, theme: component.theme, strings: component.strings, animationCache: component.context.animationCache, animationRenderer: component.context.animationRenderer)
                titleView.manualLayout = true
                self.titleView = titleView
                self.addSubview(titleView)
            }

            titleView.theme = component.theme
            titleView.strings = component.strings
            titleView.setTitle(component.title, animated: false)
            let titleContentRect = titleView.updateLayoutInternal(size: layoutSize, transition: transition.containedViewLayoutTransition, constrainAccessories: component.preferLeading)
            let centerContentOffsetX = -max(0.0, titleContentRect.maxX - 2.0 - (availableSize.width - rightButtonsExtent))

            titleView.openStatusSetup = { [weak self] sourceView in
                guard let self else {
                    return
                }
                self.component?.openStatusSetup(sourceView)
            }
            titleView.toggleIsLocked = { [weak self] in
                guard let self else {
                    return
                }
                self.component?.toggleIsLocked()
            }

            let titleOffset: CGFloat
            if component.preferLeading {
                titleOffset = bandMinX - titleContentRect.minX
            } else if component.title.activity {
                titleOffset = 0.0
            } else {
                titleOffset = centerContentOffsetX * component.sideContentFraction
            }
            titleTransition.setFrame(view: titleView, frame: CGRect(origin: CGPoint(x: titleOffset, y: 0.0), size: layoutSize))

            return availableSize
        }
    }

    func makeView() -> View {
        return View(frame: CGRect())
    }

    func update(view: View, availableSize: CGSize, state: EmptyComponentState, environment: Environment<NavigationBarTitleEnvironment>, transition: ComponentTransition) -> CGSize {
        return view.update(component: self, availableSize: availableSize, state: state, environment: environment, transition: transition)
    }
}
