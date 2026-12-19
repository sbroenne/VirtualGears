import Foundation
import XCTest
@testable import VirtualGearsCore

final class TrainerModelTests: XCTestCase {
    func testTheTrainerTheAppWasMeasuredAgainstIsSupported() {
        XCTAssertEqual(
            TrainerModel.compatibility(forAdvertisedName: "Wahoo KICKR 2A93"),
            .supported
        )
    }

    func testGenericKickrNameWithDeviceSuffixIsRecognised() {
        for name in ["Wahoo KICKR 0000", "WAHOO KICKR FFFF", "wahoo kickr abcd"] {
            XCTAssertEqual(
                TrainerModel.compatibility(forAdvertisedName: name),
                .supported,
                "\(name) should be treated as supported"
            )
        }
    }

    func testUntestedKickrsCanBeSelectedWithOrWithoutTheWahooPrefix() {
        for model in ["SNAP", "Bike", "BIKE SHIFT", "ROLLR", "MOVE", "CORE"] {
            for prefix in ["", "Wahoo "] {
                let name = "\(prefix)KICKR \(model) 1234"
                XCTAssertTrue(TrainerModel.isKickr(advertisedName: name), name)
                let result = TrainerModel.compatibility(forAdvertisedName: name)
                XCTAssertEqual(result, .untested, name)
                XCTAssertTrue(result.isUsable, name)
            }
        }
    }

    func testOnlyKickrsAreOffered() {
        XCTAssertTrue(TrainerModel.isKickr(advertisedName: "Wahoo KICKR 2A93"))
        XCTAssertFalse(TrainerModel.isKickr(advertisedName: "TACX NEO 2T"))
        XCTAssertFalse(TrainerModel.isKickr(advertisedName: "Elite Suito"))
    }
}
