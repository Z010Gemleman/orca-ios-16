import UIKit
import Perception

/// Track each render's model reads and coalesce invalidations on the main queue.
@MainActor private protocol TrackedPage: AnyObject {
  var refreshState: RenderState { get }
  func renderProperties()
}

@MainActor private final class RenderState {
  var scheduled = false
  var generation = 0
  var rendering = false
}

extension UIResponder {
  func requestRender() {
    guard let page = self as? TrackedPage, !page.refreshState.scheduled else { return }
    page.refreshState.scheduled = true
    DispatchQueue.main.async { [weak self] in
      guard let page = self as? TrackedPage, page.refreshState.scheduled else { return }
      self?.renderNow()
    }
  }

  func renderNow() {
    guard let page = self as? TrackedPage else { return }
    let state = page.refreshState
    state.scheduled = false
    if let controller = self as? UIViewController, !controller.isViewLoaded { return }
    guard !state.rendering else { requestRender(); return }
    state.rendering = true
    defer { state.rendering = false }
    state.generation &+= 1
    let current = state.generation
    withPerceptionTracking {
      page.renderProperties()
    } onChange: { [weak self] in
      DispatchQueue.main.async {
        guard let page = self as? TrackedPage, page.refreshState.generation == current else { return }
        self?.requestRender()
      }
    }
  }
}

class TrackedController: UIViewController, TrackedPage {
  fileprivate let refreshState = RenderState()
  func renderProperties() {}
  override func viewDidLoad() { super.viewDidLoad(); requestRender() }
  override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); renderNow() }
}
class TrackedTableController: UITableViewController, TrackedPage {
  fileprivate let refreshState = RenderState()
  func renderProperties() {}
  override func viewDidLoad() { super.viewDidLoad(); requestRender() }
  override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); renderNow() }
}
class TrackedTabs: UITabBarController, TrackedPage {
  fileprivate let refreshState = RenderState()
  func renderProperties() {}
  override func viewDidLoad() { super.viewDidLoad(); requestRender() }
  override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); renderNow() }
}
class TrackedView: UIView, TrackedPage {
  fileprivate let refreshState = RenderState()
  func renderProperties() {}
  override func didMoveToWindow() { super.didMoveToWindow(); if window != nil { requestRender() } }
}
class TrackedCell: UICollectionViewCell, TrackedPage {
  fileprivate let refreshState = RenderState()
  func renderProperties() {}
  override func didMoveToWindow() { super.didMoveToWindow(); if window != nil { requestRender() } }
}

@MainActor private final class TraitRelay: UIView {
  var changed: ((UITraitCollection) -> Void)?
  override func traitCollectionDidChange(_ previous: UITraitCollection?) {
    super.traitCollectionDidChange(previous)
    guard let previous, previous.hasDifferentColorAppearance(comparedTo: traitCollection)
      || previous.preferredContentSizeCategory != traitCollection.preferredContentSizeCategory else { return }
    changed?(previous)
  }
}
extension UITraitEnvironment where Self: UIResponder {
  func watchAppearance(_ handler: @escaping (Self, UITraitCollection) -> Void) {
    guard let host = (self as? UIView) ?? (self as? UIViewController)?.view else { return }
    let relay = TraitRelay(frame: .zero)
    relay.isHidden = true
    relay.changed = { [weak self] previous in
      if let self { handler(self, previous) }
    }
    host.addSubview(relay)
  }
}

extension UIView {
  static func animateCompat(springDuration: TimeInterval, bounce: CGFloat = 0, initialSpringVelocity: CGFloat = 0,
                            delay: TimeInterval = 0, options: UIView.AnimationOptions = [],
                            animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
    animate(withDuration: springDuration, delay: delay, usingSpringWithDamping: max(0.2, 1 - bounce),
            initialSpringVelocity: initialSpringVelocity, options: options, animations: animations, completion: completion)
  }
  func compatRadius(_ radius: CGFloat) {
    layer.cornerCurve = .continuous
    layer.cornerRadius = radius
    clipsToBounds = true
  }
}
