//
//  StudioGestureUITests.swift
//  Kishi-TeishiUITests
//
//  UI/UX再設計計画 10章の検証:
//  ・3Dスタジオの上で、上下左右・画面端からドラッグしても、3Dスタジオが閉じない
//  ・「閉じる」で元の画面に戻る
//  ・文字サイズを最大にしても、クイズの「開始」ボタンが画面内にあり押せる
//

import XCTest

final class StudioGestureUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// iOS 26+ may expose the floating tab bar items as cells instead of tab-bar buttons.
    private func selectTab(_ title: String, in app: XCUIApplication) {
        let tab = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", title)).firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "\(title)タブが見つからない")
        tab.tap()
    }

    private func openFreeBicepsStudio(_ app: XCUIApplication) {
        selectTab("学ぶ", in: app)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "上腕二頭筋")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "無料の上腕二頭筋モデルが見つからない")
        row.tap()
        XCTAssertTrue(app.buttons["studio.close"].waitForExistence(timeout: 10), "3Dスタジオが開かない")
    }

    func testStudioSurvivesDragsInEveryDirection() {
        let app = XCUIApplication()
        app.launch()
        openFreeBicepsStudio(app)
        let window = app.windows.firstMatch
        let close = app.buttons["studio.close"]

        // 3Dの上で: 下へ(シートなら閉じる操作)、上へ、左右へ、左端から右へ(戻る操作)
        let drags: [(CGVector, CGVector)] = [
            (CGVector(dx: 0.5, dy: 0.25), CGVector(dx: 0.5, dy: 0.60)),
            (CGVector(dx: 0.5, dy: 0.55), CGVector(dx: 0.5, dy: 0.20)),
            (CGVector(dx: 0.2, dy: 0.35), CGVector(dx: 0.8, dy: 0.35)),
            (CGVector(dx: 0.8, dy: 0.35), CGVector(dx: 0.2, dy: 0.35)),
            (CGVector(dx: 0.01, dy: 0.40), CGVector(dx: 0.7, dy: 0.40)),
        ]
        for (from, to) in drags {
            window.coordinate(withNormalizedOffset: from).press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: to))
            XCTAssertTrue(close.waitForExistence(timeout: 2), "ドラッグ \(from)→\(to) で3Dスタジオが閉じた")
        }

        close.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "上腕二頭筋")).firstMatch.waitForExistence(timeout: 5), "閉じた後に無料プレビューへ戻らない")
    }

    /// 3Dタブ(全身モードは筋の層が非表示)を開いた後でも、筋の3Dでは筋が表示される(以前は骨しか出なかった)
    func testMuscleIsVisibleAfterVisitingBodyTab() {
        let app = XCUIApplication()
        app.launch()
        selectTab("3D", in: app)
        let canvas = app.descendants(matching: .any)["studio.canvas"]
        XCTAssertTrue(canvas.waitForExistence(timeout: 10))
        sleep(4)   // 全身の読み込みを待つ
        openFreeBicepsStudio(app)
        let shown = NSPredicate(format: "value BEGINSWITH %@ AND NOT (value == %@)", "表示中の筋", "表示中の筋 0")
        let studioCanvas = app.descendants(matching: .any).matching(identifier: "studio.canvas").firstMatch
        expectation(for: shown, evaluatedWith: studioCanvas)
        waitForExpectations(timeout: 10)
    }

    func testQuizStartButtonIsReachableAtLargestTextSize() {
        let app = XCUIApplication()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        selectTab("クイズ", in: app)
        let start = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "を開始")).firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(start.isHittable, "最大の文字サイズで「開始」ボタンが押せない")
    }
}
