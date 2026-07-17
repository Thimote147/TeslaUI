//
//  RoutePlanner.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import MapKit
import Observation

/// Drives a simple Apple Maps-style route planning flow: search a
/// destination, then compute and hold onto directions from the
/// user's current location.
@MainActor
@Observable
final class RoutePlanner {
    var searchText: String = ""
    var searchResults: [MKMapItem] = []
    var selectedDestination: MKMapItem?
    var route: MKRoute?
    var routeSteps: [MKRoute.Step] = []
    var isSearching = false
    var isCalculatingRoute = false
    var errorMessage: String?

    /// Most recently picked destinations, newest first — shown in the
    /// idle panel the way Apple Maps shows "Recents".
    private(set) var recentDestinations: [MKMapItem] = []
    private let maxRecents = 8

    /// Bumped every time a new route finishes calculating, so views can
    /// observe it with `onChange` (MKRoute itself isn't Equatable).
    private(set) var routeVersion = 0

    func search() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        errorMessage = nil
        defer { isSearching = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.resultTypes = [.address, .pointOfInterest]

        do {
            let response = try await MKLocalSearch(request: request).start()
            searchResults = response.mapItems
        } catch {
            errorMessage = error.localizedDescription
            searchResults = []
        }
    }

    func selectDestination(_ item: MKMapItem) async {
        selectedDestination = item
        searchResults = []
        searchText = item.name ?? searchText
        addToRecents(item)
        await calculateRoute(to: item)
    }

    private func addToRecents(_ item: MKMapItem) {
        let coordinate = item.location.coordinate
        recentDestinations.removeAll { existing in
            let existingCoordinate = existing.location.coordinate
            return existing.name == item.name
                && abs(existingCoordinate.latitude - coordinate.latitude) < 0.0001
                && abs(existingCoordinate.longitude - coordinate.longitude) < 0.0001
        }
        recentDestinations.insert(item, at: 0)
        if recentDestinations.count > maxRecents {
            recentDestinations.removeLast(recentDestinations.count - maxRecents)
        }
    }

    func calculateRoute(to destination: MKMapItem) async {
        isCalculatingRoute = true
        errorMessage = nil
        defer { isCalculatingRoute = false }

        let request = MKDirections.Request()
        request.source = MKMapItem.forCurrentLocation()
        request.destination = destination
        request.transportType = .automobile

        do {
            let response = try await MKDirections(request: request).calculate()
            route = response.routes.first
            routeSteps = route?.steps.filter { !$0.instructions.isEmpty } ?? []
            routeVersion += 1
        } catch {
            errorMessage = error.localizedDescription
            route = nil
            routeSteps = []
        }
    }

    func clearRoute() {
        selectedDestination = nil
        route = nil
        routeSteps = []
        searchText = ""
        searchResults = []
        errorMessage = nil
    }
}
