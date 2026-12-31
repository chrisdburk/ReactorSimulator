//
//  ReactorSimulatorTests.swift
//  ReactorSimulatorTests
//
//  Created by Christian Burkhart on 7/5/16.
//  Copyright © 2016 Christian Burkhart. All rights reserved.
//

import XCTest
import SpriteKit
@testable import ReactorSimulator

class ReactorSimulatorTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }
    
    override func tearDown() {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
        super.tearDown()
    }
    
    func testTurbineCoastsToRestAtOrBelowBoiling() {
        let scene = GameScene(size: CGSize(width: 100, height: 100))
        scene.turbineSpin = 25
        scene.heatExc = 100
        scene.turbineSpinRate()
        XCTAssertEqual(scene.turbineSpin, 15)

        scene.heatExc = 99
        for expected in [5, 0, 0] {
            scene.turbineSpinRate()
            XCTAssertEqual(scene.turbineSpin, expected)
        }
    }

    func testTurbineResumesAfterReheating() {
        let scene = GameScene(size: CGSize(width: 100, height: 100))
        scene.priTemp = 10
        scene.heatExc = 101
        scene.turbineSpinRate()
        XCTAssertEqual(scene.turbineSpin, 303)

        scene.heatExc = 100
        scene.turbineSpinRate()
        XCTAssertEqual(scene.turbineTarget, 0)
        XCTAssertEqual(scene.turbineSpin, 293)

        scene.heatExc = 101
        scene.turbineSpinRate()
        XCTAssertEqual(scene.turbineSpin, 303)
    }
    
    func testPerformanceExample() {
        // This is an example of a performance test case.
        self.measure {
            // Put the code you want to measure the time of here.
        }
    }
    
}
