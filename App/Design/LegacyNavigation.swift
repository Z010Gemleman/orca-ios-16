import UIKit

private final class CompactHeading: UIStackView {
  let heading = UILabel()
  let detail = UILabel()
  init() {
    super.init(frame: .zero)
    axis = .vertical
    alignment = .center
    heading.font = .systemFont(ofSize: 16, weight: .semibold)
    detail.font = .systemFont(ofSize: 11, weight: .regular)
    detail.textColor = .secondaryLabel
    for label in [heading, detail] {
      label.lineBreakMode = .byTruncatingTail
      label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
      addArrangedSubview(label)
    }
  }
  required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

extension UINavigationItem {
  var compatSubtitle: String? {
    get {
      if #available(iOS 26, *) { return subtitle }
      return (titleView as? CompactHeading)?.detail.text
    }
    set {
      if #available(iOS 26, *) { subtitle = newValue; return }
      guard titleView == nil || titleView is CompactHeading else { return }
      guard let newValue, !newValue.isEmpty else { titleView = nil; return }
      let heading = (titleView as? CompactHeading) ?? CompactHeading()
      heading.heading.text = title
      heading.detail.text = newValue
      heading.sizeToFit()
      if titleView !== heading { titleView = heading }
    }
  }
}

extension UIBarButtonItem {
  func setCompatCount(_ count: Int) {
    if #available(iOS 26, *) {
      badge = count > 0 ? .count(count) : nil
    } else {
      accessibilityValue = count > 0 ? String(count) : nil
      tintColor = count > 0 ? .systemOrange : nil
    }
  }
}
