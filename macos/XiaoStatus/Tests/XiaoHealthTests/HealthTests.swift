import XCTest
@testable import XiaoHealth

final class HealthEvaluatorTests: XCTestCase {
    private func reply(_ status: Int, _ body: String) -> ProbeOutcome {
        .success(HTTPReply(status: status, body: Data(body.utf8)))
    }

    func testValid200Responds() {
        XCTAssertEqual(HealthEvaluator.evaluate(reply(200, #"{"status":"ok","ts":1766250000}"#)), .responding)
    }

    func testUnexpectedBodiesAreNotResponding() {
        for body in ["", "<html>hola</html>", "[]", #"{"status":"error"}"#, #"{"ts":1}"#, #"{"status":1}"#] {
            XCTAssertEqual(HealthEvaluator.evaluate(reply(200, body)), .notResponding(.unexpectedBody), body)
        }
    }

    func testHttpErrors() {
        for code in [401, 403, 404, 500, 503] {
            XCTAssertEqual(HealthEvaluator.evaluate(reply(code, #"{"status":"ok"}"#)), .notResponding(.httpError(code)))
        }
    }

    func testOther2xxIsUnexpected() {
        XCTAssertEqual(HealthEvaluator.evaluate(reply(204, "")), .notResponding(.httpError(204)))
    }

    func testConnectionRefused() {
        XCTAssertEqual(HealthEvaluator.evaluate(.failure(.connectionRefused)), .notResponding(.connectionRefused))
    }

    func testTimeout() {
        XCTAssertEqual(HealthEvaluator.evaluate(.failure(.timedOut)), .notResponding(.timedOut))
    }

    func testUrlErrorMapping() {
        XCTAssertEqual(ProbeFailure(urlErrorCode: .cannotConnectToHost, description: "x"), .connectionRefused)
        XCTAssertEqual(ProbeFailure(urlErrorCode: .timedOut, description: "x"), .timedOut)
        XCTAssertEqual(ProbeFailure(urlErrorCode: .notConnectedToInternet, description: "x"), .other("x"))
    }
}

final class HealthTextTests: XCTestCase {
    func testNeverSaysStopped() {
        let reasons: [NotRespondingReason] = [.connectionRefused, .timedOut, .httpError(500), .unexpectedBody, .other("x")]
        var texts: [String] = []
        for state in [HealthState.checking, .responding] + reasons.map({ HealthState.notResponding($0) }) {
            texts += [HealthText.title(state), HealthText.detail(state)]
        }
        for text in texts {
            XCTAssertFalse(text.lowercased().contains("detenido"), text)
            XCTAssertFalse(text.lowercased().contains("caído"), text)
        }
    }

    func testRespondingWarnsAboutRobot() {
        XCTAssertTrue(HealthText.detail(.responding).contains("no prueba que el robot esté conectado"))
    }

    func testStatesDifferByShapeAndText() {
        let states: [HealthState] = [.checking, .responding, .notResponding(.timedOut)]
        XCTAssertEqual(Set(states.map(HealthText.symbolName)).count, 3)
        XCTAssertEqual(Set(states.map(HealthText.title)).count, 3)
    }

    func testReasonsAreDistinct() {
        let reasons: [NotRespondingReason] = [.connectionRefused, .timedOut, .httpError(500), .unexpectedBody]
        XCTAssertEqual(Set(reasons.map(HealthText.reasonText)).count, 4)
    }
}

final class CheckerTests: XCTestCase {
    struct Fake: HealthTransport {
        let outcome: ProbeOutcome
        func get(_ url: URL, timeout: TimeInterval) async -> ProbeOutcome {
            XCTAssertEqual(url.absoluteString, "http://127.0.0.1:8120/api/health")
            XCTAssertLessThanOrEqual(timeout, 5)
            return outcome
        }
    }

    func testCheckerUsesTransport() async {
        let ok = ProbeOutcome.success(HTTPReply(status: 200, body: Data(#"{"status":"ok","ts":1}"#.utf8)))
        let state = await HealthChecker(transport: Fake(outcome: ok)).check()
        XCTAssertEqual(state, .responding)
        let refused = await HealthChecker(transport: Fake(outcome: .failure(.connectionRefused))).check()
        XCTAssertEqual(refused, .notResponding(.connectionRefused))
    }

    func testPollingIsGentle() {
        XCTAssertGreaterThanOrEqual(XiaoEndpoint.pollInterval, 15)
    }
}
