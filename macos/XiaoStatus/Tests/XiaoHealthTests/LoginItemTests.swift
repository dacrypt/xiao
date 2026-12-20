import XCTest
@testable import XiaoHealth

final class LoginItemTests: XCTestCase {
    func testNeverRegisteredIsOffAndUsable() {
        // macOS devuelve .notFound para una app que nunca se ha registrado: no es un fallo de la copia.
        for status in [LoginItemStatus.notFound, .notRegistered] {
            let view = LoginItemView(status: status, inApplications: true)
            XCTAssertFalse(view.isOn)
            XCTAssertTrue(view.canToggle)
            XCTAssertEqual(view.text, "Estado leído de macOS: desactivado.")
        }
    }

    func testEnabledAndPendingApproval() {
        let on = LoginItemView(status: .enabled, inApplications: true)
        XCTAssertTrue(on.isOn)
        XCTAssertTrue(on.text.contains("activado"))
        let pending = LoginItemView(status: .requiresApproval, inApplications: true)
        XCTAssertTrue(pending.isOn)
        XCTAssertTrue(pending.text.contains("falta tu aprobación"))
    }

    func testOutsideApplicationsCannotTurnOnButCanTurnOff() {
        let off = LoginItemView(status: .notFound, inApplications: false)
        XCTAssertFalse(off.canToggle)
        XCTAssertNotNil(off.hint)
        let on = LoginItemView(status: .enabled, inApplications: false)
        XCTAssertTrue(on.canToggle)
        XCTAssertNil(LoginItemView(status: .notFound, inApplications: true).hint)
    }

    func testRegistrationThatDidNotStickIsReported() {
        XCTAssertNotNil(LoginItemView.problem(wanted: true, status: .notFound))
        XCTAssertNotNil(LoginItemView.problem(wanted: true, status: .notRegistered))
        XCTAssertNil(LoginItemView.problem(wanted: true, status: .enabled))
        XCTAssertNil(LoginItemView.problem(wanted: true, status: .requiresApproval))
        XCTAssertNotNil(LoginItemView.problem(wanted: false, status: .enabled))
        XCTAssertNil(LoginItemView.problem(wanted: false, status: .notFound))
    }

    func testApplicationsFolders() {
        let home = "/Users/ana"
        XCTAssertTrue(InstallLocation.isApplications("/Applications/XiaoStatus.app", home: home))
        XCTAssertTrue(InstallLocation.isApplications("/Users/ana/Applications/XiaoStatus.app", home: home))
        XCTAssertFalse(InstallLocation.isApplications("/Users/ana/xiao/macos/XiaoStatus/build/XiaoStatus.app", home: home))
        XCTAssertFalse(InstallLocation.isApplications("/ApplicationsX/XiaoStatus.app", home: home))
        XCTAssertFalse(InstallLocation.isApplications("/private/var/folders/x/AppTranslocation/1/d/XiaoStatus.app", home: home))
    }
}
