import XCTest

@MainActor
final class ImageChensongFovbaUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.terminate()
        sleep(1)
        app.launchArguments = ["-icfUITest", "-ApplePersistenceIgnoreState", "YES"]
        app.launchEnvironment["ICF_UI_TEST"] = "1"
        app.launch()
        let monitor = addUIInterruptionMonitor(withDescription: "system-permissions") { alert in
            for label in ["允许", "允许访问所有照片", "Allow", "Allow Full Access", "好"] {
                let button = alert.buttons[label]
                if button.exists {
                    button.tap()
                    return true
                }
            }
            return false
        }
        _ = monitor
    }

    override func tearDownWithError() throws {
        app = nil
    }

    private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testPrimaryNavigationAndPaywall() throws {
        XCTAssertTrue(app.buttons["tab.icfHome"].waitForExistence(timeout: 20))
        snapshot("01-home-expanded")

        app.swipeUp()
        sleep(1)
        snapshot("02-home-collapsed")
        if app.buttons["home.switchStyle"].waitForExistence(timeout: 4) {
            app.buttons["home.switchStyle"].tap()
            sleep(1)
            XCTAssertTrue(app.staticTexts["开始创作"].waitForExistence(timeout: 6))
            snapshot("03-secondary-home")
            if app.buttons["secondary.switchStyle"].waitForExistence(timeout: 4) {
                app.buttons["secondary.switchStyle"].tap()
            }
            sleep(1)
        }

        app.buttons["tab.icfMine"].tap()
        XCTAssertTrue(app.staticTexts["我的"].waitForExistence(timeout: 8))
        snapshot("04-mine")

        let card = app.buttons["mine.memberCard"]
        if card.exists {
            card.tap()
            XCTAssertTrue(app.buttons["关闭"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["恢复购买"].exists)
            XCTAssertTrue(app.buttons["恢复购买"].isHittable)
            XCTAssertTrue(app.buttons["会员服务协议"].isHittable)
            let subscribe = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '立即订阅'")).firstMatch
            XCTAssertTrue(subscribe.exists)
            XCTAssertTrue(subscribe.isHittable)
            snapshot("05-paywall")
            app.buttons["关闭"].tap()
            sleep(1)
            snapshot("06-mine-after-paywall")
        }

        app.buttons["tab.icfCamera"].tap()
        sleep(2)
        snapshot("07-camera")
        if app.buttons["camera.shutter"].waitForExistence(timeout: 8) {
            app.buttons["camera.shutter"].tap()
            sleep(3)
            if app.buttons["保存"].waitForExistence(timeout: 8) {
                snapshot("08-photo-result")
                if app.buttons["去修图"].waitForExistence(timeout: 4) {
                    app.buttons["去修图"].tap()
                    XCTAssertTrue(app.staticTexts["图片美化"].waitForExistence(timeout: 8))
                    snapshot("09-editor-tools")
                    if app.buttons["调整"].exists {
                        app.buttons["调整"].tap()
                        sleep(1)
                        snapshot("10-editor-adjust")
                    }
                    if app.buttons["editor.close"].exists { app.buttons["editor.close"].tap() }
                    sleep(1)
                }
                if app.buttons["返回"].exists { app.buttons["返回"].firstMatch.tap() }
            }
        }
        app.buttons["tab.icfHome"].tap()
        XCTAssertTrue(app.buttons["tab.icfHome"].waitForExistence(timeout: 5))
    }

    func testCreativeRoutes() throws {
        XCTAssertTrue(app.buttons["tab.icfHome"].waitForExistence(timeout: 20))
        if app.buttons["故事拼图"].waitForExistence(timeout: 4) {
            app.buttons["故事拼图"].firstMatch.tap()
            XCTAssertTrue(app.navigationBars["拼图"].waitForExistence(timeout: 8))
            snapshot("11-collage-category")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        sleep(1)
        if app.staticTexts["用 AI 把照片变成电影感海报"].waitForExistence(timeout: 4) {
            app.staticTexts["用 AI 把照片变成电影感海报"].tap()
            XCTAssertTrue(app.navigationBars["AI百变风"].waitForExistence(timeout: 8))
            snapshot("12-ai-poster")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        sleep(1)
        snapshot("13-home-restored")
    }

    func testOnboardingFlow() throws {
        app.terminate()
        sleep(1)
        app.launchArguments = ["-icfResetState"]
        app.launch()
        XCTAssertTrue(app.buttons["同意并继续"].waitForExistence(timeout: 12))
        snapshot("14-privacy-consent")
        app.buttons["同意并继续"].tap()
        XCTAssertTrue(app.buttons["继续"].waitForExistence(timeout: 8))
        snapshot("15-onboarding-page1")
        app.buttons["继续"].tap()
        sleep(1)
        snapshot("16-onboarding-page2")
        app.buttons["继续"].tap()
        sleep(1)
        let subscribe = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '立即订阅'")).firstMatch
        XCTAssertTrue(subscribe.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["恢复购买"].isHittable)
        snapshot("17-onboarding-paywall")
        XCTAssertTrue(app.buttons["关闭"].isHittable)
        app.buttons["关闭"].tap()
        XCTAssertTrue(app.buttons["tab.icfHome"].waitForExistence(timeout: 8))
        snapshot("18-onboarding-complete-home")
    }

}
