import SwiftUI
import UIKit

@MainActor
enum PageSlot: Equatable {
    case page(Int)
    case nextChapter(title: String)
    case previousChapter(title: String)
}

@MainActor
final class PageContentViewController: UIViewController {
    let chapterID: String
    let slot: PageSlot
    let layoutRevision: Int

    init(
        chapterID: String,
        slot: PageSlot,
        layoutRevision: Int,
        pages: [NSAttributedString],
        theme: ReaderTheme,
        fontChoice: ReaderFontChoice
    ) {
        self.chapterID = chapterID
        self.slot = slot
        self.layoutRevision = layoutRevision
        super.init(nibName: nil, bundle: nil)

        view.backgroundColor = theme.uiBackgroundColor

        switch slot {
        case .page(let index):
            let textView = UITextView()
            textView.isEditable = false
            textView.isSelectable = false
            textView.isScrollEnabled = false
            textView.isUserInteractionEnabled = false
            textView.backgroundColor = .clear
            textView.textContainerInset = .zero
            textView.textContainer.lineFragmentPadding = 0
            textView.translatesAutoresizingMaskIntoConstraints = false
            if pages.indices.contains(index) {
                textView.attributedText = pages[index]
            }
            view.addSubview(textView)
            NSLayoutConstraint.activate([
                textView.topAnchor.constraint(equalTo: view.topAnchor, constant: 12),
                textView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12),
                textView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
                textView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
            ])

        case .nextChapter(let title):
            mountChapterCurtain(
                eyebrow: "NEXT CHAPTER",
                title: title,
                hint: "Release to continue →",
                theme: theme,
                fontChoice: fontChoice
            )

        case .previousChapter(let title):
            mountChapterCurtain(
                eyebrow: "PREVIOUS CHAPTER",
                title: title,
                hint: "← Release to go back",
                theme: theme,
                fontChoice: fontChoice
            )
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func mountChapterCurtain(
        eyebrow: String,
        title: String,
        hint: String,
        theme: ReaderTheme,
        fontChoice: ReaderFontChoice
    ) {
        let eyebrowLabel = UILabel()
        eyebrowLabel.text = eyebrow
        eyebrowLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        eyebrowLabel.textColor = theme.uiSecondaryTextColor
        eyebrowLabel.textAlignment = .center

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = fontChoice.uiFont(size: 22, isBold: true)
        titleLabel.textColor = theme.uiTextColor
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0

        let hintLabel = UILabel()
        hintLabel.text = hint
        hintLabel.font = .systemFont(ofSize: 13, weight: .medium)
        hintLabel.textColor = theme.uiSecondaryTextColor
        hintLabel.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [eyebrowLabel, titleLabel, hintLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }
}

@MainActor
struct BookPageCurlView: UIViewControllerRepresentable {
    let chapterID: String
    let pages: [NSAttributedString]
    let currentPageIndex: Int
    let theme: ReaderTheme
    let fontChoice: ReaderFontChoice
    let nextChapterTitle: String?
    let previousChapterTitle: String?
    let layoutRevision: Int
    let onPageChanged: (Int) -> Void
    let onAdvanceChapter: () -> Void
    let onRetreatChapter: () -> Void
    let onToggleChrome: () -> Void
    let onInteractionStarted: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pageVC = UIPageViewController(
            transitionStyle: .pageCurl,
            navigationOrientation: .horizontal,
            options: nil
        )
        pageVC.isDoubleSided = false
        pageVC.view.backgroundColor = theme.uiBackgroundColor
        pageVC.view.layer.speed = 0.5
        pageVC.dataSource = context.coordinator
        pageVC.delegate = context.coordinator

        // Disable UIPageViewController's built-in tap gestures so center tap toggles chrome cleanly
        for recognizer in pageVC.gestureRecognizers where recognizer is UITapGestureRecognizer {
            recognizer.isEnabled = false
        }

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false

        for recognizer in pageVC.gestureRecognizers {
            if let pan = recognizer as? UIPanGestureRecognizer {
                tap.require(toFail: pan)
                let proxy = PanSensitivityProxy(originalDelegate: pan.delegate)
                context.coordinator.panProxies.append(proxy)
                pan.delegate = proxy
            }
        }

        pageVC.view.addGestureRecognizer(tap)

        context.coordinator.pageViewController = pageVC
        let initialVC = context.coordinator.makeViewController(for: .page(clampedIndex(currentPageIndex)))
        pageVC.setViewControllers([initialVC], direction: .forward, animated: false)
        return pageVC
    }

    func updateUIViewController(_ pageVC: UIPageViewController, context: Context) {
        context.coordinator.parent = self
        pageVC.view.backgroundColor = theme.uiBackgroundColor

        guard !context.coordinator.isTransitioning else { return }

        let targetIndex = clampedIndex(currentPageIndex)
        let currentVC = pageVC.viewControllers?.first as? PageContentViewController

        let needsReload = currentVC == nil
            || currentVC?.chapterID != chapterID
            || currentVC?.layoutRevision != layoutRevision
            || currentVC?.slot != .page(targetIndex)

        if needsReload {
            let vc = context.coordinator.makeViewController(for: .page(targetIndex))
            pageVC.setViewControllers([vc], direction: .forward, animated: false)
        }
    }

    private func clampedIndex(_ index: Int) -> Int {
        guard !pages.isEmpty else { return 0 }
        return min(max(0, index), pages.count - 1)
    }

    @MainActor
    final class PanSensitivityProxy: NSObject, UIGestureRecognizerDelegate {
        weak var originalDelegate: (any UIGestureRecognizerDelegate)?

        init(originalDelegate: (any UIGestureRecognizerDelegate)?) {
            self.originalDelegate = originalDelegate
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if let pan = gestureRecognizer as? UIPanGestureRecognizer {
                let velocity = pan.velocity(in: pan.view)
                let horizontal = abs(velocity.x)
                let vertical = abs(velocity.y)
                guard horizontal >= 85, horizontal > vertical * 1.75 else {
                    return false
                }
            }
            return originalDelegate?.gestureRecognizerShouldBegin?(gestureRecognizer) ?? true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            originalDelegate?.gestureRecognizer?(
                gestureRecognizer,
                shouldRecognizeSimultaneouslyWith: otherGestureRecognizer
            ) ?? false
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            originalDelegate?.gestureRecognizer?(
                gestureRecognizer,
                shouldRequireFailureOf: otherGestureRecognizer
            ) ?? false
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            originalDelegate?.gestureRecognizer?(
                gestureRecognizer,
                shouldBeRequiredToFailBy: otherGestureRecognizer
            ) ?? false
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            originalDelegate?.gestureRecognizer?(gestureRecognizer, shouldReceive: touch) ?? true
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: BookPageCurlView
        weak var pageViewController: UIPageViewController?
        var isTransitioning = false
        var panProxies: [PanSensitivityProxy] = []
        private var lastTapTurnTime: Date = .distantPast

        init(parent: BookPageCurlView) {
            self.parent = parent
        }

        func makeViewController(for slot: PageSlot) -> PageContentViewController {
            PageContentViewController(
                chapterID: parent.chapterID,
                slot: slot,
                layoutRevision: parent.layoutRevision,
                pages: parent.pages,
                theme: parent.theme,
                fontChoice: parent.fontChoice
            )
        }

        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard recognizer.state == .ended,
                  let view = recognizer.view,
                  view.bounds.width > 0 else { return }

            let location = recognizer.location(in: view)
            let ratio = location.x / view.bounds.width

            if ratio < 0.13 {
                guard Date().timeIntervalSince(lastTapTurnTime) >= 0.3 else { return }
                lastTapTurnTime = Date()
                turnPageBackward()
            } else if ratio > 0.87 {
                guard Date().timeIntervalSince(lastTapTurnTime) >= 0.3 else { return }
                lastTapTurnTime = Date()
                turnPageForward()
            } else {
                parent.onToggleChrome()
            }
        }

        private func turnPageForward() {
            guard let pageVC = pageViewController, !isTransitioning else { return }
            parent.onInteractionStarted()

            let currentIndex = (pageVC.viewControllers?.first as? PageContentViewController).flatMap { vc -> Int? in
                if case .page(let idx) = vc.slot { return idx }
                return nil
            } ?? parent.currentPageIndex

            if currentIndex + 1 < parent.pages.count {
                let nextIdx = currentIndex + 1
                let nextVC = makeViewController(for: .page(nextIdx))
                isTransitioning = true
                pageVC.setViewControllers([nextVC], direction: .forward, animated: true) { [weak self] completed in
                    Task { @MainActor in
                        self?.isTransitioning = false
                        if completed {
                            self?.parent.onPageChanged(nextIdx)
                        }
                    }
                }
            } else if parent.nextChapterTitle != nil {
                parent.onAdvanceChapter()
            }
        }

        private func turnPageBackward() {
            guard let pageVC = pageViewController, !isTransitioning else { return }
            parent.onInteractionStarted()

            let currentIndex = (pageVC.viewControllers?.first as? PageContentViewController).flatMap { vc -> Int? in
                if case .page(let idx) = vc.slot { return idx }
                return nil
            } ?? parent.currentPageIndex

            if currentIndex > 0 {
                let prevIdx = currentIndex - 1
                let prevVC = makeViewController(for: .page(prevIdx))
                isTransitioning = true
                pageVC.setViewControllers([prevVC], direction: .reverse, animated: true) { [weak self] completed in
                    Task { @MainActor in
                        self?.isTransitioning = false
                        if completed {
                            self?.parent.onPageChanged(prevIdx)
                        }
                    }
                }
            } else if parent.previousChapterTitle != nil {
                parent.onRetreatChapter()
            }
        }

        // MARK: - UIPageViewControllerDataSource

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? {
            guard let contentVC = viewController as? PageContentViewController else { return nil }
            switch contentVC.slot {
            case .page(let idx):
                if idx > 0 {
                    return makeViewController(for: .page(idx - 1))
                } else if let prevTitle = parent.previousChapterTitle {
                    return makeViewController(for: .previousChapter(title: prevTitle))
                }
                return nil
            case .nextChapter:
                guard !parent.pages.isEmpty else { return nil }
                return makeViewController(for: .page(parent.pages.count - 1))
            case .previousChapter:
                return nil
            }
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? {
            guard let contentVC = viewController as? PageContentViewController else { return nil }
            switch contentVC.slot {
            case .page(let idx):
                if idx + 1 < parent.pages.count {
                    return makeViewController(for: .page(idx + 1))
                } else if let nextTitle = parent.nextChapterTitle {
                    return makeViewController(for: .nextChapter(title: nextTitle))
                }
                return nil
            case .previousChapter:
                guard !parent.pages.isEmpty else { return nil }
                return makeViewController(for: .page(0))
            case .nextChapter:
                return nil
            }
        }

        // MARK: - UIPageViewControllerDelegate

        func pageViewController(
            _ pageViewController: UIPageViewController,
            willTransitionTo pendingViewControllers: [UIViewController]
        ) {
            isTransitioning = true
            parent.onInteractionStarted()
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            isTransitioning = false
            guard completed,
                  let activeVC = pageViewController.viewControllers?.first as? PageContentViewController else {
                return
            }

            switch activeVC.slot {
            case .page(let idx):
                parent.onPageChanged(idx)
            case .nextChapter:
                parent.onAdvanceChapter()
            case .previousChapter:
                parent.onRetreatChapter()
            }
        }
    }
}
