import SwiftUI
import UIKit




private struct FullscreenSheetBackgroundKey: PreferenceKey {
    static var defaultValue: AnyView? { nil }

    static func reduce(value: inout AnyView?, nextValue: () -> AnyView?) {
        if let next = nextValue() {
            value = next
        }
    }
}

extension View {
    func fullscreenSheetBackground<Background: View>(
        @ViewBuilder content: () -> Background
    ) -> some View {
        preference(key: FullscreenSheetBackgroundKey.self, value: AnyView(content()))
    }

    func fullscreenSheet<Content: View>(
        showDragIndicator: Bool = true,
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        fullscreenSheet(
            showDragIndicator: showDragIndicator,
            isPresented: isPresented,
            content: content
        ) {
            Color.background
        }
    }

    func fullscreenSheet<Content: View, Background: View>(
        showDragIndicator: Bool = true,
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder background: @escaping () -> Background
    ) -> some View {
        fullScreenCover(isPresented: isPresented) {
            FullscreenSheet(content: content, background: background)
        }
    }
}

fileprivate struct FullscreenSheet<Content: View, Background: View>: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @State private var offset: CGFloat = 0
    @State private var scrollDisabled: Bool = false

    @ViewBuilder var content: Content
    @ViewBuilder var background: Background

    var body: some View {
        content
            .scrollDisabled(scrollDisabled)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
            .offset(y: offset)
            .gesture(
                CustomPanGesture { gesture in
                    let state = gesture.state
                    let halfHeight = windowSize.height / 2
                    
                    let translation = min(max(gesture.translation(in: gesture.view).y, 0), windowSize.height)
                    let velocity = min(max(gesture.velocity(in: gesture.view).y, 0), halfHeight)
                    
                    switch state {
                    case .began:
                        offset = translation
                        scrollDisabled = true
                    case .changed:
                        guard scrollDisabled else { return }
                        offset = translation
                    case .ended, .cancelled, .failed:
                        gesture.isEnabled = false
                        
                        if translation + velocity > halfHeight {
                            withAnimation(.snappy(duration: 0.3, extraBounce: 0)) {
                                offset = windowSize.height
                            }
                            
                            Task {
                                try? await Task.sleep(for: .seconds(0.3))
                                var transaction = Transaction()
                                transaction.disablesAnimations = true
                                withTransaction(transaction) {
                                    dismiss()
                                }
                            }
                        } else {
                            withAnimation(.snappy(duration: 0.3, extraBounce: 0)) {
                                offset = 0
                            }
                            
                            Task {
                                try? await Task.sleep(for: .seconds(0.3))
                                scrollDisabled = false
                                gesture.isEnabled = true
                            }
                        }
                    default: ()
                        
                    }
                }
            )
//            .presentationBackground {
//                ConcentricRectangle()
//                    .fill(.red)
//                    .offset(y: offset)
//            }
            .backgroundPreferenceValue(FullscreenSheetBackgroundKey.self) { customBackground in
                // This transparent host reads the preference; the presentation renders the background.
                Color.clear
                    .allowsHitTesting(false)
                    .presentationBackground {
                        Group {
                            if let customBackground {
                                customBackground
                            } else {
                                background
                            }
                        }
                        .offset(y: offset)
//                        .clipShape(
//                            ConcentricRectangle()
//                                .offset(y: offset)
//
//
//                        )

//                        .ignoresSafeArea()


//                        .allowsHitTesting(false)
                    }

            }
            // Keep this sheet's background preference inside its own presentation.
            .transformPreference(FullscreenSheetBackgroundKey.self) { $0 = nil }
    }
    
    var windowSize: CGSize {
        if let window = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow {
            return window.screen.bounds.size
        }
        
        return .zero
    }
    
    
}


fileprivate struct CustomPanGesture: UIGestureRecognizerRepresentable {
    var handle: (UIPanGestureRecognizer) -> ()

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let gesture = UIPanGestureRecognizer()
        gesture.delegate = context.coordinator
        return gesture
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {

    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        handle(recognizer)
    }

    class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let panGesture = gestureRecognizer as? UIPanGestureRecognizer else {
                return false
            }
            
            let velocity = panGesture.velocity(in: panGesture.view).y
            var offset: CGFloat = 0
            
            if let cView = otherGestureRecognizer.view as? UICollectionView {
                offset = cView.contentOffset.y + cView.adjustedContentInset.top
            }

            if let sView = otherGestureRecognizer.view as? UIScrollView {
                offset = sView.contentOffset.y + sView.adjustedContentInset.top
            }
            
            let isElligible = Int(offset) <= 1 && velocity > 0
            
            return isElligible
        }
        
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            let status = (gestureRecognizer.view?.gestureRecognizers?.contains(where: {
                ($0.name ?? "").localizedStandardContains("zoom")
            })) ?? false
            
            return !status
        }
    }
    
    
}



#Preview {
    @Previewable @State var isPresented = true

    Button("Open Fullscreen Sheet") {
        isPresented = true
    }
    .fullscreenSheet(isPresented: $isPresented) {
        ScrollView {
            VStack(spacing: 24) {
                Text("Pull down to close")
                    .font(.title.bold())
                ForEach(0..<30) { index in
                    Text("Row \(index + 1)")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(32)
            .padding(.top, 48)
        }
    } background: {
        Rectangle()
            .fill(.red)
    }
}
