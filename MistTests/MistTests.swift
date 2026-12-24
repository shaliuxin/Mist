//
//  MistTests.swift
//  MistTests
//
//  Created by Nindi Gill on 8/12/2022.
//

import XCTest
@testable import Mist

final class MistTests: XCTestCase {
    func test() {
        XCTAssertTrue(true)
    }

    func testSystemLanguageDetection() {
        let defaults: UserDefaults = .standard
        let original: [String]? = defaults.array(forKey: "AppleLanguages") as? [String]
        defer {
            if let original {
                defaults.set(original, forKey: "AppleLanguages")
            } else {
                defaults.removeObject(forKey: "AppleLanguages")
            }
        }

        defaults.set(["zh-Hans-CN", "en-US"], forKey: "AppleLanguages")
        XCTAssertEqual(LocalizationManager.systemLprojName(), "zh-Hans")

        defaults.set(["en-US", "zh-Hans-CN"], forKey: "AppleLanguages")
        XCTAssertEqual(LocalizationManager.systemLprojName(), "en")
    }

    func testLocalizationBundles() {
        for name in ["en", "zh-Hans"] {
            guard
                let path: String = Bundle.main.path(forResource: name, ofType: "lproj"),
                let bundle: Bundle = Bundle(path: path) else {
                XCTFail("Missing \(name).lproj in test host bundle")
                continue
            }

            let expected: String = name == "zh-Hans" ? "刷新" : "Refresh"
            XCTAssertEqual(bundle.localizedString(forKey: "Refresh", value: nil, table: nil), expected)
        }
    }
}
