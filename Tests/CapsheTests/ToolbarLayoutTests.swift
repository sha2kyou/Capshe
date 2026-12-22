import AppKit
import XCTest
@testable import Capshe

final class ToolbarLayoutTests: XCTestCase {
    func testDefaultPlacesCropBeforeRotate() throws {
        let primary = ToolbarLayout.default.primary
        let cropIndex = try XCTUnwrap(primary.firstIndex(of: .crop))
        XCTAssertEqual(primary[cropIndex + 1], .rotate)
        XCTAssertNil(ToolbarItemID.crop.editTool)
        XCTAssertEqual(ToolbarItemID.crop.kind, .toggleAction)
        XCTAssertNotNil(ToolbarItemID.crop.iconImage(pointSize: 16))
    }

    func testDefaultIncludesEveryToolOnce() {
        let layout = ToolbarLayout.default
        let tools = layout.primary + layout.side + layout.hidden
        XCTAssertEqual(tools.count, ToolbarItemID.allCases.count)
        XCTAssertEqual(Set(tools), Set(ToolbarItemID.allCases))
    }

    func testCustomLayoutRoundTrip() throws {
        var layout = ToolbarLayout.default
        layout.primary.removeAll { $0 == .crop }
        layout.hidden.append(.crop)
        layout.side.reverse()
        let data = try JSONEncoder().encode(layout)
        XCTAssertEqual(try JSONDecoder().decode(ToolbarLayout.self, from: data), layout)
    }

    func testDefaultPlacesSpotlightBetweenMarkerAndMosaic() throws {
        let primary = ToolbarLayout.default.primary
        let markerIndex = try XCTUnwrap(primary.firstIndex(of: .marker))
        let spotlightIndex = try XCTUnwrap(primary.firstIndex(of: .spotlight))
        let mosaicIndex = try XCTUnwrap(primary.firstIndex(of: .mosaic))

        XCTAssertEqual(spotlightIndex, markerIndex + 1)
        XCTAssertEqual(mosaicIndex, spotlightIndex + 1)
    }

    func testSpotlightToolbarSymbolExistsOnSupportedmacOS() {
        XCTAssertNotNil(
            NSImage(
                systemSymbolName: ToolbarItemID.spotlight.symbolName,
                accessibilityDescription: nil
            )
        )
    }
}
