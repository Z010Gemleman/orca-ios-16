import UIKit

/// Also used as a table cell's content configuration in the diff viewer.
struct LegacyEmptyConfiguration: UIContentConfiguration {
  struct TextProperties {
    var font: UIFont
    var color: UIColor
    var numberOfLines = 0
  }

  struct ImageProperties {
    var tintColor: UIColor = .secondaryLabel
  }

  struct ButtonProperties {
    var primaryAction: UIAction?
    var menu: UIMenu?
    var isEnabled = true
  }

  var image: UIImage?
  var imageProperties = ImageProperties()
  var text: String?
  var textProperties = TextProperties(font: .preferredFont(forTextStyle: .title2), color: .label)
  var secondaryText: String?
  var secondaryTextProperties = TextProperties(font: .preferredFont(forTextStyle: .body), color: .secondaryLabel)
  var button = UIButton.Configuration.tinted()
  var buttonProperties = ButtonProperties()
  var secondaryButton = UIButton.Configuration.plain()
  var secondaryButtonProperties = ButtonProperties()
  var directionalLayoutMargins = NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)
  fileprivate var isLoading = false

  static func empty() -> Self { Self() }

  static func loading() -> Self {
    var result = Self()
    result.isLoading = true
    result.textProperties = TextProperties(font: .preferredFont(forTextStyle: .body), color: .secondaryLabel)
    return result
  }

  static func search() -> Self {
    var result = Self()
    result.image = UIImage(systemName: "magnifyingglass", withConfiguration: UIImage.SymbolConfiguration(pointSize: 34))
    result.text = String(localized: "common.noMatch.title", defaultValue: "No matches")
    return result
  }

  func makeContentView() -> UIView & UIContentView { LegacyEmptyView(configuration: self) }
  func updated(for state: UIConfigurationState) -> Self { self }
}

final class LegacyEmptyView: UIView, UIContentView {
  var configuration: UIContentConfiguration {
    didSet {
      if let old = oldValue as? LegacyEmptyConfiguration {
        if let action = old.buttonProperties.primaryAction { primary.removeAction(action, for: .primaryActionTriggered) }
        if let action = old.secondaryButtonProperties.primaryAction { secondary.removeAction(action, for: .primaryActionTriggered) }
      }
      apply()
    }
  }
  private let scroll = UIScrollView()
  private let stack = UIStackView()
  private let spinner = UIActivityIndicatorView(style: .large)
  private let icon = UIImageView()
  private let heading = UILabel()
  private let detail = UILabel()
  private let primary = UIButton(type: .system)
  private let secondary = UIButton(type: .system)

  init(configuration: LegacyEmptyConfiguration) {
    self.configuration = configuration
    super.init(frame: .zero)
    scroll.translatesAutoresizingMaskIntoConstraints = false
    scroll.contentInsetAdjustmentBehavior = .never
    scroll.scrollsToTop = false
    scroll.delaysContentTouches = false
    addSubview(scroll)
    stack.translatesAutoresizingMaskIntoConstraints = false
    stack.axis = .vertical
    stack.alignment = .center
    stack.spacing = 12
    scroll.addSubview(stack)
    icon.contentMode = .scaleAspectFit
    spinner.accessibilityLabel = String(localized: "common.loading", defaultValue: "Loading…")
    for item in [spinner, icon, heading, detail, primary, secondary] as [UIView] {
      stack.addArrangedSubview(item)
    }
    stack.setCustomSpacing(6, after: heading)

    // Headers and cells size to the stack. In a fixed viewport center it, scrolling only on overflow.
    let content = scroll.contentLayoutGuide
    let frame = scroll.frameLayoutGuide
    let fitContent = content.heightAnchor.constraint(equalTo: stack.heightAnchor)
    fitContent.priority = UILayoutPriority(249)
    let fitFrame = frame.heightAnchor.constraint(equalTo: content.heightAnchor)
    fitFrame.priority = UILayoutPriority(248)
    NSLayoutConstraint.activate([
      scroll.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
      scroll.topAnchor.constraint(equalTo: layoutMarginsGuide.topAnchor),
      scroll.bottomAnchor.constraint(equalTo: layoutMarginsGuide.bottomAnchor),
      content.widthAnchor.constraint(equalTo: frame.widthAnchor),
      content.heightAnchor.constraint(greaterThanOrEqualTo: frame.heightAnchor),
      stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
      stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
      stack.topAnchor.constraint(greaterThanOrEqualTo: content.topAnchor),
      fitContent, fitFrame,
    ])
    apply()
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

  // Leave pull-to-refresh and controls behind a transparent empty state reachable.
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard let hit = super.hitTest(point, with: event) else { return nil }
    if hit.isDescendant(of: primary) || hit.isDescendant(of: secondary) { return hit }
    return scroll.contentSize.height > scroll.bounds.height && hit !== self ? hit : nil
  }

  private func apply() {
    guard let config = configuration as? LegacyEmptyConfiguration else { return }
    directionalLayoutMargins = config.directionalLayoutMargins
    if config.isLoading { spinner.startAnimating() } else { spinner.stopAnimating() }
    spinner.isHidden = !config.isLoading
    icon.image = config.image
    icon.tintColor = config.imageProperties.tintColor
    icon.isHidden = config.image == nil
    setLabel(heading, config.text, config.textProperties)
    setLabel(detail, config.secondaryText, config.secondaryTextProperties)
    setButton(primary, config.button, config.buttonProperties)
    setButton(secondary, config.secondaryButton, config.secondaryButtonProperties)
  }

  private func setLabel(_ label: UILabel, _ text: String?, _ properties: LegacyEmptyConfiguration.TextProperties) {
    label.font = properties.font
    label.adjustsFontForContentSizeCategory = true
    label.textAlignment = .center
    label.numberOfLines = properties.numberOfLines
    label.textColor = properties.color
    label.text = text
    label.isHidden = text?.isEmpty != false
  }

  private func setButton(_ button: UIButton, _ style: UIButton.Configuration, _ properties: LegacyEmptyConfiguration.ButtonProperties) {
    var style = style
    if let action = properties.primaryAction {
      if style.title == nil && style.attributedTitle == nil { style.title = action.title }
      if style.image == nil { style.image = action.image }
      button.addAction(action, for: .primaryActionTriggered)
    }
    button.configuration = style
    button.menu = properties.menu
    button.showsMenuAsPrimaryAction = properties.menu != nil && properties.primaryAction == nil
    button.isEnabled = properties.isEnabled
    button.isHidden = style.title?.isEmpty != false && style.attributedTitle == nil && style.image == nil && !style.showsActivityIndicator
  }
}

@MainActor private var legacyEmptyViewKey: UInt8 = 0

extension UIViewController {
  // ChatMCPSheet returns an erased configuration. Keep that interface here, as UIKit does.
  var legacyEmptyConfiguration: UIContentConfiguration? {
    get { legacyEmptyView?.configuration }
    set {
      let current = legacyEmptyView
      guard let config = newValue as? LegacyEmptyConfiguration else {
        guard let current else { return }
        if let table = viewIfLoaded as? UITableView, table.backgroundView === current {
          table.backgroundView = nil
        }
        current.removeFromSuperview()
        legacyEmptyView = nil
        return
      }
      if let current {
        current.configuration = config
        return
      }
      let empty = LegacyEmptyView(configuration: config)
      legacyEmptyView = empty
      if let table = view as? UITableView {
        table.backgroundView = empty
      } else {
        empty.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(empty)
        let area = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
          empty.topAnchor.constraint(equalTo: area.topAnchor),
          empty.bottomAnchor.constraint(equalTo: area.bottomAnchor),
          empty.leadingAnchor.constraint(equalTo: area.leadingAnchor),
          empty.trailingAnchor.constraint(equalTo: area.trailingAnchor),
        ])
      }
    }
  }

  private var legacyEmptyView: LegacyEmptyView? {
    get { objc_getAssociatedObject(self, &legacyEmptyViewKey) as? LegacyEmptyView }
    set { objc_setAssociatedObject(self, &legacyEmptyViewKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
  }
}
