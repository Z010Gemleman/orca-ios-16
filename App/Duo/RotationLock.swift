import UIKit

@MainActor
enum RotationLock {
  private static let key = "orca.rotationLock"

  /// Whether the held screen is the unfolded one, and whether it is held on its side: a launch the other way up turns
  /// back to this before it holds again.
  private struct Held: Equatable {
    var unfolded: Bool
    var landscape: Bool

    init(_ scene: UIWindowScene) {
      let size = scene.coordinateSpace.bounds.size
      unfolded = min(size.width, size.height) > 600
      landscape = scene.interfaceOrientation.isLandscape
    }

    init(saved: Int) {
      unfolded = saved & 1 != 0
      landscape = saved & 2 != 0
    }

    var saved: Int { (unfolded ? 1 : 0) | (landscape ? 2 : 0) }
  }

  private static var held = (UserDefaults.standard.object(forKey: key) as? Int).map(Held.init(saved:)) {
    didSet { UserDefaults.standard.set(held?.saved, forKey: key) }
  }
  private static var holding = false

  static var isOn: Bool { held != nil }

  static func toggle(in scene: UIWindowScene?) {
    guard let scene else { return }
    held = isOn ? nil : Held(scene)
    follow(scene)
  }

  /// Call when the scene appears and each time its geometry changes.
  static func follow(_ scene: UIWindowScene) {
    let now = Held(scene)
    if let held, held.unfolded != now.unfolded { self.held = now }
    let holds = held == now
    guard holds != holding else { return }
    holding = holds
    for window in scene.windows {
      var page = window.rootViewController
      while let current = page {
        current.setNeedsUpdateOfSupportedInterfaceOrientations()
        page = current.presentedViewController
      }
    }
  }

  static func orientations(for window: UIWindow?) -> UIInterfaceOrientationMask {
    let normal: UIInterfaceOrientationMask = UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
    guard holding, let orientation = window?.windowScene?.interfaceOrientation, orientation != .unknown else { return normal }
    return UIInterfaceOrientationMask(rawValue: 1 << orientation.rawValue)
  }
}
