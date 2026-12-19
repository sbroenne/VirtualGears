import XCTest
@testable import VirtualGearsCore

/// The found-devices list, from the point of view of somebody reaching for a
/// row on a phone propped on the handlebars.
final class DeviceListTests: XCTestCase {
    private func candidate(
        _ id: UUID,
        _ name: String,
        _ compatibility: TrainerCompatibility = .untested
    ) -> BluetoothCandidate {
        BluetoothCandidate(id: id, name: name, compatibility: compatibility)
    }

    func testDevicesKeepTheOrderTheyWereFoundIn() {
        let first = UUID()
        let second = UUID()
        var list: [BluetoothCandidate] = []
        list.absorb(candidate(first, "KICKR 1234"))
        list.absorb(candidate(second, "KICKR 5678"))

        // A row that moves while somebody is reaching for it is how the wrong
        // trainer gets tapped.
        XCTAssertEqual(list.map(\.id), [first, second])
    }

    func testRepeatedSightingsAreNotWorthRedrawing() {
        let id = UUID()
        var list: [BluetoothCandidate] = []
        XCTAssertTrue(list.absorb(candidate(id, "KICKR 1234")))

        XCTAssertFalse(list.absorb(candidate(id, "KICKR 1234")))
    }

    func testSomethingTheRiderCanReadAlwaysUpdates() {
        let id = UUID()
        var list: [BluetoothCandidate] = []
        list.absorb(candidate(id, "Unnamed trainer"))

        XCTAssertTrue(
            list.absorb(candidate(id, "KICKR 1234")),
            "A device that finally reports its name must show it"
        )
        XCTAssertTrue(
            list.absorb(candidate(id, "KICKR 1234", .supported)),
            "And so must a change in whether it is known to work"
        )
        XCTAssertEqual(list.count, 1, "It is still one trainer, not three")
    }

    func testSingleClickGetsOneShortGracePeriodDespiteRepeatedAdvertisements() {
        let start = ContinuousClock.now
        var scan = ClickDiscovery(startingAt: start)
        let click = candidate(UUID(), "Zwift Click")
        scan.observe(click, at: start + .milliseconds(100))
        scan.observe(click, at: start + .seconds(1))

        XCTAssertNil(scan.choice(at: start + .milliseconds(1_599)))
        XCTAssertEqual(scan.choice(at: start + .milliseconds(1_600)), .connect(click.id))
    }

    func testTwoClicksWithTheSameNameRequireIdentification() {
        let start = ContinuousClock.now
        var scan = ClickDiscovery(startingAt: start)
        scan.observe(candidate(UUID(), "Zwift Click"), at: start)
        scan.observe(candidate(UUID(), "Zwift Click"), at: start + .milliseconds(80))

        XCTAssertEqual(scan.choice(at: start + .milliseconds(1_500)), .ask)
        XCTAssertEqual(scan.choice(at: start + DeviceDiscoveryPolicy.searchDuration), .ask)
    }

    func testLateFirstClickLeavesTimeForAReplacementAcrossTheSearchTimeout() {
        let start = ContinuousClock.now
        var scan = ClickDiscovery(startingAt: start)
        let timeout = start + DeviceDiscoveryPolicy.searchDuration
        scan.observe(candidate(UUID(), "Saved Click"), at: timeout - .milliseconds(100))
        XCTAssertNil(scan.choice(at: timeout))
        scan.observe(candidate(UUID(), "Replacement Click"), at: timeout + .milliseconds(300))

        XCTAssertEqual(scan.choice(at: timeout + .milliseconds(1_400)), .ask)
    }

    func testIncompatibleDeviceDoesNotStartTheGracePeriodOrEnterTheChoice() {
        let start = ContinuousClock.now
        var scan = ClickDiscovery(startingAt: start)
        scan.observe(candidate(UUID(), "Other", .unsupported(model: "Other", reason: "Not a Click")),
                     at: start)
        XCTAssertNil(scan.choice(at: start + .seconds(2)))
        XCTAssertEqual(scan.choice(at: start + DeviceDiscoveryPolicy.searchDuration), .ask)
        XCTAssertTrue(scan.candidates.isEmpty)
    }
}
