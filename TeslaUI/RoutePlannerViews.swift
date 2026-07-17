//
//  RoutePlannerViews.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import SwiftUI
import MapKit

/// The destination search field, shared between NavView's landscape
/// floating card and the portrait BottomPanel.
struct DestinationSearchBar: View {
    @Bindable var routePlanner: RoutePlanner

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search destination", text: $routePlanner.searchText)
                .textFieldStyle(.plain)
                .onSubmit {
                    Task { await routePlanner.search() }
                }
            if !routePlanner.searchText.isEmpty {
                Button {
                    routePlanner.clearRoute()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Scrollable body shown below the search field: the active route summary
/// and steps, search results, recents, or an empty-state hint — whichever
/// applies. Shared between the landscape card and the portrait panel.
struct RouteResultsBody: View {
    let routePlanner: RoutePlanner

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let route = routePlanner.route {
                routeSummary(route)
                Divider()
                stepsRows(routePlanner.routeSteps)
            } else if routePlanner.isSearching || routePlanner.isCalculatingRoute {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(16)
            } else if !routePlanner.searchResults.isEmpty {
                resultRows
            } else if !routePlanner.recentDestinations.isEmpty {
                recentsSection
            } else {
                emptyState
            }
        }
    }

    private var resultRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(routePlanner.searchResults.enumerated()), id: \.offset) { _, item in
                Button {
                    Task { await routePlanner.selectDestination(item) }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name ?? "Unknown place")
                            .font(.body)
                            .foregroundStyle(.primary)
                        if let address = item.address?.fullAddress {
                            Text(address)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 12)
            }
        }
    }

    private var recentsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Recents")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 4)

            ForEach(Array(routePlanner.recentDestinations.enumerated()), id: \.offset) { _, item in
                Button {
                    Task { await routePlanner.selectDestination(item) }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundStyle(.secondary)
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name ?? "Unknown place")
                                .font(.body)
                                .foregroundStyle(.primary)
                            if let address = item.address?.fullAddress {
                                Text(address)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 42)
            }
        }
    }

    private func routeSummary(_ route: MKRoute) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(formattedTravelTime(route.expectedTravelTime))
                    .font(.title2.bold())
                Text(formattedDistance(route.distance))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                routePlanner.clearRoute()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }

    private func stepsRows(_ steps: [MKRoute.Step]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "arrow.turn.up.right")
                        .foregroundStyle(.tint)
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.instructions)
                            .font(.subheadline)
                        if step.distance > 0 {
                            Text(formattedDistance(step.distance))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                Divider().padding(.leading, 42)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "signpost.right.and.left")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)
            Text("Search a destination to get directions")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }

    private func formattedDistance(_ meters: CLLocationDistance) -> String {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .naturalScale
        formatter.unitStyle = .medium
        return formatter.string(from: Measurement(value: meters, unit: UnitLength.meters))
    }

    private func formattedTravelTime(_ seconds: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: seconds) ?? ""
    }
}

/// Whether there's anything for `RouteResultsBody` to actually show —
/// used by callers to decide whether to reserve scroll space at all.
extension RoutePlanner {
    var hasScrollableRouteContent: Bool {
        route != nil
            || isSearching
            || isCalculatingRoute
            || !searchResults.isEmpty
            || !recentDestinations.isEmpty
    }
}
