import SwiftUI
import UIKit

@MainActor
private struct CrossDissolvePageView: UIViewRepresentable {
    let pageKey: String
    let attributedText: NSAttributedString
    let theme: ReaderTheme
    let isHiddenByCard: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = theme.uiBackgroundColor
        container.isUserInteractionEnabled = false

        let textView = UITextView()
        textView.isEditable = false
        textView.isSelectable = false
        textView.isScrollEnabled = false
        textView.isUserInteractionEnabled = false
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.attributedText = attributedText

        container.addSubview(textView)
        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            textView.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),
            textView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            textView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24)
        ])

        context.coordinator.textView = textView
        context.coordinator.lastPageKey = pageKey
        return container
    }

    func updateUIView(_ container: UIView, context: Context) {
        container.backgroundColor = theme.uiBackgroundColor
        guard let textView = context.coordinator.textView else { return }

        if context.coordinator.lastPageKey != pageKey {
            context.coordinator.lastPageKey = pageKey
            if isHiddenByCard {
                context.coordinator.transitionToken += 1
                textView.alpha = 1
                textView.attributedText = attributedText
                return
            }

            context.coordinator.transitionToken += 1
            let token = context.coordinator.transitionToken
            let nextText = attributedText
            let coordinator = context.coordinator

            UIView.animate(
                withDuration: 0.22,
                delay: 0,
                options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction]
            ) {
                textView.alpha = 0
            } completion: { _ in
                guard coordinator.transitionToken == token else { return }
                textView.attributedText = nextText
                UIView.animate(
                    withDuration: 0.28,
                    delay: 0.02,
                    options: [.curveEaseInOut, .allowUserInteraction]
                ) {
                    textView.alpha = 1
                }
            }
        } else if !textView.attributedText.isEqual(to: attributedText) {
            textView.attributedText = attributedText
        }
    }

    @MainActor
    final class Coordinator {
        weak var textView: UITextView?
        var lastPageKey: String?
        var transitionToken: Int = 0
    }
}

@MainActor
struct BookPageFadeView: View {
    private enum ChapterCardState: Equatable {
        case next(title: String)
        case previous(title: String)

        var eyebrow: String {
            switch self {
            case .next: "NEXT CHAPTER"
            case .previous: "PREVIOUS CHAPTER"
            }
        }

        var title: String {
            switch self {
            case .next(let title), .previous(let title): title
            }
        }

        var hint: String {
            switch self {
            case .next: "Swipe or tap to continue →"
            case .previous: "← Swipe or tap to go back"
            }
        }
    }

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

    @State private var chapterCard: ChapterCardState?
    @State private var lastDisplayedCard: ChapterCardState?
    @State private var didTriggerSwipe = false
    @State private var lastTurnTime: Date = .distantPast

    private var clampedIndex: Int {
        guard !pages.isEmpty else { return 0 }
        return min(max(0, currentPageIndex), pages.count - 1)
    }

    private var pageKey: String {
        "\(chapterID)-\(layoutRevision)-\(clampedIndex)"
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                theme.backgroundColor

                if pages.indices.contains(clampedIndex) {
                    CrossDissolvePageView(
                        pageKey: pageKey,
                        attributedText: pages[clampedIndex],
                        theme: theme,
                        isHiddenByCard: chapterCard != nil
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(chapterCard == nil ? 1 : 0)
                    .animation(
                        chapterCard == nil
                            ? .easeInOut(duration: 0.28).delay(0.22)
                            : .easeOut(duration: 0.20),
                        value: chapterCard
                    )
                }

                if let card = chapterCard ?? lastDisplayedCard {
                    VStack(spacing: 12) {
                        Text(card.eyebrow)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(theme.secondaryTextColor)

                        Text(card.title)
                            .font(fontChoice.font(size: 22, weight: .bold))
                            .foregroundStyle(theme.textColor)
                            .multilineTextAlignment(.center)

                        Text(card.hint)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                    .padding(.horizontal, 32)
                    .opacity(chapterCard != nil ? 1 : 0)
                    .animation(
                        chapterCard != nil
                            ? .easeInOut(duration: 0.28).delay(0.22)
                            : .easeOut(duration: 0.20),
                        value: chapterCard
                    )
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { location in
                handleTap(at: location, totalWidth: geo.size.width)
            }
            .gesture(
                DragGesture(minimumDistance: 24, coordinateSpace: .local)
                    .onChanged { value in
                        handleDragChanged(value)
                    }
                    .onEnded { value in
                        handleDragEnd(value)
                    }
            )
            .onChange(of: chapterID) { _, _ in
                chapterCard = nil
                lastDisplayedCard = nil
            }
        }
    }

    private func setChapterCard(_ newCard: ChapterCardState?) {
        if let newCard {
            lastDisplayedCard = newCard
        }
        chapterCard = newCard
    }

    private func handleTap(at location: CGPoint, totalWidth: CGFloat) {
        guard totalWidth > 0 else { return }
        let ratio = location.x / totalWidth

        if ratio < 0.13 {
            guard Date().timeIntervalSince(lastTurnTime) >= 0.45 else { return }
            lastTurnTime = Date()
            turnBackward()
        } else if ratio > 0.87 {
            guard Date().timeIntervalSince(lastTurnTime) >= 0.45 else { return }
            lastTurnTime = Date()
            turnForward()
        } else {
            onToggleChrome()
        }
    }

    private func handleDragChanged(_ value: DragGesture.Value) {
        let dx = value.translation.width
        let dy = value.translation.height
        guard abs(dx) > abs(dy) * 1.5 else { return }

        onInteractionStarted()

        if !didTriggerSwipe, abs(dx) >= 60 {
            didTriggerSwipe = true
            if dx < 0 {
                turnForward()
            } else {
                turnBackward()
            }
        }
    }

    private func handleDragEnd(_ value: DragGesture.Value) {
        let alreadyTriggered = didTriggerSwipe
        didTriggerSwipe = false

        let dx = value.translation.width
        let dy = value.translation.height
        guard !alreadyTriggered, abs(dx) > abs(dy) * 1.5 else { return }

        let predictedDx = value.predictedEndTranslation.width
        if dx <= -60 || predictedDx <= -95 {
            turnForward()
        } else if dx >= 60 || predictedDx >= 95 {
            turnBackward()
        }
    }

    private func turnForward() {
        onInteractionStarted()
        if case .next = chapterCard {
            onAdvanceChapter()
            return
        }
        if case .previous = chapterCard {
            setChapterCard(nil)
            return
        }
        if clampedIndex + 1 < pages.count {
            onPageChanged(clampedIndex + 1)
        } else if let nextTitle = nextChapterTitle {
            setChapterCard(.next(title: nextTitle))
        }
    }

    private func turnBackward() {
        onInteractionStarted()
        if case .previous = chapterCard {
            onRetreatChapter()
            return
        }
        if case .next = chapterCard {
            setChapterCard(nil)
            return
        }
        if clampedIndex > 0 {
            onPageChanged(clampedIndex - 1)
        } else if let prevTitle = previousChapterTitle {
            setChapterCard(.previous(title: prevTitle))
        }
    }
}
