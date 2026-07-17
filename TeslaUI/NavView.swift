//
//  NavView.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import SwiftUI
import MapKit

struct NavView: View {
    let routePlanner: RoutePlanner
    let locationManager: LocationManager

    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)

    // MARK: Sidebar | Map split state (vertical in portrait, horizontal in landscape)

    @State private var splitFraction: CGFloat = 0.5

    /// Current height of the landscape route card, snapped to one of three
    /// sizes by the drag gesture on its grabber.
    @State private var cardHeight: CGFloat = 100
    @GestureState private var cardDragOffset: CGFloat = 0

    /// Size of the invisible touch target used to grab the divider — much
    /// bigger than the visible handle so it's easy to find and drag,
    /// even when a pane is fully collapsed.
    private let hitTargetWidth: CGFloat = 44
    /// Visible width of the little grab indicator.
    private let handleVisualWidth: CGFloat = 4
    /// Below this width, a pane's content fades out completely.
    private let contentRevealThreshold: CGFloat = 90

    var body: some View {
        // Two readers, two jobs. The outer one does NOT ignore the safe
        // area, so it reports the true content area TabView leaves once it
        // reserves space for its tab bar — that's what decides `isPortrait`
        // and sizes/places BottomPanel so it sits above the bar. The inner
        // one wraps the Sidebar/map split and DOES ignore the safe area, so
        // the split still bleeds edge-to-edge (status bar, tab bar, home
        // indicator) exactly as before — its own `geometry.size` reflects
        // the true full-screen size once ignoresSafeArea is applied to it.
        GeometryReader { outerGeometry in
            let isPortrait = outerGeometry.size.height > outerGeometry.size.width

            ZStack(alignment: .bottom) {
                GeometryReader { geometry in
                    let totalExtent = isPortrait ? geometry.size.height : geometry.size.width
                    let primaryExtent = min(max(totalExtent * splitFraction, 0), totalExtent)
                    let secondaryExtent = totalExtent - primaryExtent
                    let handleCenter = min(
                        max(primaryExtent, hitTargetWidth / 2),
                        max(totalExtent - hitTargetWidth / 2, hitTargetWidth / 2)
                    )
                    let mapPaneWidth = isPortrait ? geometry.size.width : secondaryExtent
                    let mapPaneHeight = isPortrait ? secondaryExtent : geometry.size.height

                    ZStack(alignment: .topLeading) {
                        Group {
                            if isPortrait {
                                VStack(spacing: 0) {
                                    leftPane(opacity: contentOpacity(for: primaryExtent))
                                        .frame(height: primaryExtent)
                                        .clipped()

                                    mapPane(
                                        width: mapPaneWidth,
                                        height: mapPaneHeight,
                                        opacity: contentOpacity(for: secondaryExtent),
                                        showsOwnCard: false
                                    )
                                    .frame(height: secondaryExtent)
                                    .clipped()
                                }
                            } else {
                                HStack(spacing: 0) {
                                    leftPane(opacity: contentOpacity(for: primaryExtent))
                                        .frame(width: primaryExtent)
                                        .clipped()

                                    mapPane(
                                        width: mapPaneWidth,
                                        height: mapPaneHeight,
                                        opacity: contentOpacity(for: secondaryExtent),
                                        showsOwnCard: true
                                    )
                                    .frame(width: secondaryExtent)
                                    .clipped()
                                }
                            }
                        }

                        handle(isPortrait: isPortrait)
                            .position(
                                x: isPortrait ? geometry.size.width / 2 : handleCenter,
                                y: isPortrait ? handleCenter : geometry.size.height / 2
                            )
                            .gesture(
                                DragGesture(minimumDistance: 0, coordinateSpace: .named("navSplitContainer"))
                                    .onChanged { value in
                                        let position = isPortrait ? value.location.y : value.location.x
                                        splitFraction = min(max(position / totalExtent, 0), 1)
                                    }
                            )
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .coordinateSpace(name: "navSplitContainer")
                }
                .ignoresSafeArea()

                // The Find My-style sheet only makes sense in portrait,
                // floating over the map portion of the split; landscape
                // uses NavView's own floating card inside mapPane instead.
                // Sized from `outerGeometry` (the safe content area), so it
                // naturally sits above the system tab bar instead of
                // overlapping it.
                if isPortrait {
                    BottomPanel(routePlanner: routePlanner, screenHeight: outerGeometry.size.height)
                        .padding(.bottom, 8)
                }
            }
        }
        .onChange(of: routePlanner.routeVersion) {
            guard let route = routePlanner.route else { return }
            let padded = route.polyline.boundingMapRect.insetBy(
                dx: -route.polyline.boundingMapRect.width * 0.2,
                dy: -route.polyline.boundingMapRect.height * 0.2
            )
            withAnimation {
                cameraPosition = .rect(padded)
            }
        }
    }

    private func handle(isPortrait: Bool) -> some View {
        ZStack {
            Color.clear
                .frame(
                    width: isPortrait ? nil : hitTargetWidth,
                    height: isPortrait ? hitTargetWidth : nil
                )
                .contentShape(Rectangle())
            Capsule()
                .fill(Color.secondary)
                .frame(
                    width: isPortrait ? 32 : handleVisualWidth,
                    height: isPortrait ? handleVisualWidth : 32
                )
                .shadow(radius: 1)
        }
        .frame(
            width: isPortrait ? nil : hitTargetWidth,
            height: isPortrait ? hitTargetWidth : nil
        )
    }

    private func contentOpacity(for extent: CGFloat) -> Double {
        guard extent > 0 else { return 0 }
        guard extent < contentRevealThreshold else { return 1 }
        return Double(extent / contentRevealThreshold)
    }

    private func leftPane(opacity: Double) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "sidebar.left")
                .font(.system(size: 40))
                .foregroundStyle(.tint)
            Text("Sidebar")
                .font(.headline)
        }
        .opacity(opacity)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
    }

    // MARK: - Map

    private var mapContent: some View {
        Map(position: $cameraPosition) {
            UserAnnotation()

            if let destination = routePlanner.selectedDestination {
                Marker(item: destination)
            }

            if let route = routePlanner.route {
                MapPolyline(route.polyline)
                    .stroke(.blue, lineWidth: 5)
            }
        }
        .mapStyle(.standard)
        .mapControls {
            MapUserLocationButton()
            MapPitchToggle()
            MapCompass()
            MapScaleView()
        }
    }

    /// The map pane. In landscape it hosts its own floating search/route
    /// card; in portrait, the Find My-style BottomPanel (rendered by the
    /// parent ZStack, over the whole screen) covers that job instead.
    private func mapPane(width: CGFloat, height: CGFloat, opacity: Double, showsOwnCard: Bool) -> some View {
        ZStack(alignment: .bottomLeading) {
            mapContent

            if showsOwnCard {
                routeCard(width: width, height: height)
                    .padding(16)
            }
        }
        .opacity(opacity)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Search + directions card, confined to the map pane's own bounds
    /// (a real `.sheet` is a window-level presentation and can't be
    /// constrained to part of the screen, so this stays a normal subview).
    /// Its grabber drags between a compact/medium/large height, with a
    /// Liquid Glass background via `glassEffect`.
    private func routeCard(width: CGFloat, height: CGFloat) -> some View {
        let cardWidth = max(min(320, width - 32), 220)
        let compactHeight = min(100, max(height - 32, 80))
        let mediumHeight = min(height * 0.5, height - 32)
        let largeHeight = min(height * 0.85, height - 32)
        let liveHeight = min(max(cardHeight - cardDragOffset, compactHeight), largeHeight)

        // Only reserve/force the scroll height once there's real content to
        // show, or the user is actively dragging it open — otherwise the
        // card just hugs the search field instead of leaving dead space
        // below it while sitting idle at its compact size.
        let isInteracting = cardDragOffset != 0
        let isExpanded = cardHeight > compactHeight + 0.5
        let showsScrollArea = routePlanner.hasScrollableRouteContent || isInteracting || isExpanded
        // Only force the exact drag height while actively dragging or once
        // expanded past compact. Otherwise cap at that height instead of
        // forcing it, so short content hugs its own size instead of
        // padding out to the full compact height.
        let forcesExactHeight = isInteracting || isExpanded
        let drag = dragGesture(compact: compactHeight, medium: mediumHeight, large: largeHeight)

        return VStack(spacing: 0) {
            // The draggable header: grabber + search field + error text.
            // Sliding down from anywhere in this header collapses the
            // card, like native Maps/Find My. Deliberately does NOT
            // extend behind the ScrollView below — a single DragGesture
            // sharing that region with the ScrollView's own pan gesture
            // caused laggy, delayed touch recognition on both.
            VStack(spacing: 0) {
                grabber

                DestinationSearchBar(routePlanner: routePlanner)
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 14)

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
        .frame(width: cardWidth)
        .frame(
            minHeight: (showsScrollArea && forcesExactHeight) ? liveHeight : nil,
            maxHeight: showsScrollArea ? liveHeight : nil,
            alignment: .top
        )
        .glassEffect(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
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
            .updating($cardDragOffset) { value, state, _ in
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
    NavView(routePlanner: RoutePlanner(), locationManager: LocationManager())
}
