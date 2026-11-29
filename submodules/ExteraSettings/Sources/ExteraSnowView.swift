import UIKit

/// The header variant of Telegram Android's SnowflakesEffect. The renderer is also used by the settings preview.
public final class ExteraSnowView: UIView {
    private struct Particle {
        var position: CGPoint
        let velocity: CGVector
        let diameter: CGFloat
        let lifetime: TimeInterval
        var age: TimeInterval = 0

        var opacity: CGFloat {
            if self.age < 0.2 {
                let fade = self.age / 0.2
                return CGFloat(fade * fade)
            }
            let remaining = max(0, (self.lifetime - self.age) / (self.lifetime - 0.2))
            return CGFloat(remaining * remaining)
        }
    }

    private final class TickTarget: NSObject {
        weak var owner: ExteraSnowView?
        @objc func tick(_ link: CADisplayLink) { self.owner?.advance(to: link.timestamp) }
    }

    private let target = TickTarget()
    private var displayLink: CADisplayLink?
    private var particles: [Particle] = []
    private var lastTime: CFTimeInterval?
    private var births = 0.0
    private var active = false
    private var color = UIColor.label

    public override init(frame: CGRect) {
        super.init(frame: frame)
        self.target.owner = self
        self.isOpaque = false
        self.backgroundColor = .clear
        self.isUserInteractionEnabled = false
        self.accessibilityElementsHidden = true
        self.clipsToBounds = true
        let notifications = NotificationCenter.default
        notifications.addObserver(self, selector: #selector(self.playbackEnvironmentChanged(_:)), name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        notifications.addObserver(self, selector: #selector(self.playbackEnvironmentChanged(_:)), name: .NSProcessInfoPowerStateDidChange, object: nil)
        notifications.addObserver(self, selector: #selector(self.playbackEnvironmentChanged(_:)), name: UIScene.didActivateNotification, object: nil)
        notifications.addObserver(self, selector: #selector(self.playbackEnvironmentChanged(_:)), name: UIScene.willDeactivateNotification, object: nil)
    }

    required init?(coder: NSCoder) { return nil }

    deinit { self.displayLink?.invalidate() }

    public func update(active: Bool, color: UIColor) {
        self.active = active
        self.color = color
        self.updatePlayback()
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        self.updatePlayback()
    }

    @objc private func playbackEnvironmentChanged(_ notification: Notification) {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in self?.playbackEnvironmentChanged(notification) }
            return
        }
        let deactivating = notification.name == UIScene.willDeactivateNotification
            && (notification.object as? UIScene) === self.window?.windowScene
        self.updatePlayback(deactivating: deactivating)
    }

    private func updatePlayback(deactivating: Bool = false) {
        let enabled = !deactivating && self.active && self.window?.windowScene?.activationState == .foregroundActive
            && !UIAccessibility.isReduceMotionEnabled && !ProcessInfo.processInfo.isLowPowerModeEnabled
        self.isHidden = !enabled
        if enabled {
            guard self.displayLink == nil else { return }
            let link = CADisplayLink(target: self.target, selector: #selector(TickTarget.tick(_:)))
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 25, maximum: 30, preferred: 30)
            link.add(to: .main, forMode: .common)
            self.displayLink = link
        } else {
            self.displayLink?.invalidate()
            self.displayLink = nil
            self.lastTime = nil
            self.births = 0
            self.particles.removeAll(keepingCapacity: true)
            self.setNeedsDisplay()
        }
    }

    private func advance(to time: CFTimeInterval) {
        guard self.window?.windowScene?.activationState == .foregroundActive else { return }
        let dt = min(1.0 / 24.0, max(0, time - (self.lastTime ?? time)))
        self.lastTime = time
        guard self.bounds.width > 1, self.bounds.height > 20, dt > 0 else { return }
        for i in self.particles.indices {
            self.particles[i].age += dt
            let velocity = self.particles[i].velocity
            self.particles[i].position.x += velocity.dx * dt
            self.particles[i].position.y += velocity.dy * dt
        }
        self.particles.removeAll { $0.age >= $0.lifetime || $0.position.y > self.bounds.maxY + 3 }
        self.births += dt * 18
        let count = Int(self.births)
        self.births -= Double(count)
        for _ in 0..<min(count, max(0, 40 - self.particles.count)) {
            let angle = CGFloat.random(in: -.pi / 9 ... .pi / 9)
            let speed = CGFloat.random(in: 40...48)
            let position = CGPoint(x: CGFloat.random(in: 0...self.bounds.width),
                y: CGFloat.random(in: 0...max(0, self.bounds.height - 20)))
            self.particles.append(Particle(position: position,
                velocity: CGVector(dx: speed * sin(angle), dy: speed * cos(angle)),
                diameter: Bool.random() ? 2.5 : 1, lifetime: Double.random(in: 2...2.1)))
        }
        self.setNeedsDisplay()
    }

    public override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.setFillColor(self.color.resolvedColor(with: self.traitCollection).cgColor)
        for particle in self.particles {
            context.setAlpha(particle.opacity * 0.58)
            let radius = particle.diameter / 2
            context.fillEllipse(in: CGRect(x: particle.position.x - radius, y: particle.position.y - radius,
                width: particle.diameter, height: particle.diameter))
        }
    }
}
