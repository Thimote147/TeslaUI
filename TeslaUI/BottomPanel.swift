//
//  BottomPanel.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import SwiftUI

/// Portrait-only search/route panel: a full-width, drag-resizable glass
/// sheet docked to the bottom edge of the Nav screen, floating above the
/// map and the system tab bar. It only ever hosts search content — tab
/// switching stays with the one real system tab bar, so its position
/// never depends on which tab (or panel) happens to be showing.
struct BottomPanel: View {
    let routePlanner: RoutePlanner
    let screenHeight: CGFloat

    @State private var cardHeight: CGFloat = 100
    @GestureState private var dragOffset: CGFloat = 0

    var body: some View {
        let compactHeight = min(100, max(screenHeight - 32, 80))
        let mediumHeight = min(screenHeight * 0.5, screenHeight - 32)
        let largeHeight = min(screenHeight * 0.85, screenHeight - 32)
        let liveHeight = min(max(cardHeight - dragOffset, compactHeight), largeHeight)

        let isInteracting = dragOffset != 0
        let isExpanded = cardHeight > compactHeight + 0.5
        let showsScrollArea = routePlanner.hasScrollableRouteContent || isInteracting || isExpanded
        // Only force the exact drag height while actively dragging or once
        // expanded past compact. Otherwise cap at that height instead of
        // forcing it, so short content (e.g. a single recent) hugs its own
        // size instead of padding out to the full compact height.
        let forcesExactHeight = isInteracting || isExpanded
        let drag = dragGesture(compact: compactHeight, medium: mediumHeight, large: largeHeight)

        VStack(spacing: 0) {
            // The draggable header: grabber + search field + error text.
            // Sliding down from anywhere in this header collapses the
            // sheet, like native Maps/Find My. Deliberately does NOT
            // extend behind the ScrollView below — a single DragGesture
            // sharing that region with the ScrollView's own pan gesture
            // caused laggy, delayed touch recognition on both.
            VStack(spacing: 0) {
                grabber

                DestinationSearchBar(routePlanner: routePlanner)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)

                if let message = routePlanner.errorMessage {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
            }
            .contentShape(Rectangle())
            .gesture(drag)

            if showsScrollArea {
                ScrollView {
                    RouteResultsBody(routePlanner: routePlanner)
                }
            }
        }
        .frame(
            minHeight: (showsScrollArea && forcesExactHeight) ? liveHeight : nil,
            maxHeight: showsScrollArea ? liveHeight : nil,
            alignment: .top
        )
        .frame(maxWidth: .infinity)
        .glassEffect(in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, y: -4)
        .padding(.horizontal, 12)
    }

    private var grabber: some View {
        Capsule()
            .fill(Color.secondary.opacity(0.5))
            .frame(width: 36, height: 5)
            .padding(.top, 4)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
    }

    private func dragGesture(compact: CGFloat, medium: CGFloat, large: CGFloat) -> some Gesture {
        DragGesture()
            .updating($dragOffset) { value, state, _ in
                state = value.translation.height
            }
            .onEnded { value in
                let proposed = min(max(cardHeight - value.translation.height, compact), large)
                let candidates = [compact, medium, large]
                let nearest = candidates.min(by: { abs($0 - proposed) < abs($1 - proposed) }) ?? compact
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    cardHeight = nearest
                }
            }
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        Color.gray
        BottomPanel(routePlanner: RoutePlanner(), screenHeight: 800)
            .padding(.bottom, 8)
    }
    .ignoresSafeArea()
}
