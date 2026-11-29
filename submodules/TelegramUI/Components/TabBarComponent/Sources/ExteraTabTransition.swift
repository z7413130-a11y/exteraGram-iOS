import ComponentFlow
import ExteraSettings

public func exteraTabSelectionTransition(_ motion: ExteraMotion) -> ComponentTransition {
    let motion = motion.forTarget(.tabs)
    guard motion.allowsMotion else { return .immediate }
    let duration = motion.duration(0.4)
    switch motion.style {
    case .telegram: return .spring(duration: duration)
    case .spring: return ComponentTransition(animation: .curve(duration: duration, curve: .custom(0.2, 0.90 + Float(motion.springStrength) / 400, 0.29, 1.0)))
    case .smooth: return .easeInOut(duration: duration)
    case .system: return ComponentTransition(animation: .curve(duration: duration, curve: .slide))
    case .scale: return .easeInOut(duration: duration * 0.65)
    case .minimal: return .immediate
    }
}
