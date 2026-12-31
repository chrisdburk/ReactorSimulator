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
    
    private func makeReactorScene() -> GameScene {
        let scene = GameScene(size: CGSize(width: 100, height: 100))
        scene.reactor = SKSpriteNode()
        scene.reactorPosition = 50
        scene.primaryFlow = 0
        scene.reactTemp = 800
        return scene
    }

    func testLossAndRestorationOfPrimaryFlow() {
        let scene = makeReactorScene()
        scene.primaryFlow = 100
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, 793)

        scene.primaryFlow = 0
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, 813)

        scene.primaryFlow = 100
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, 806)
        XCTAssertEqual(scene.reactTarget, 500)
    }

    func testReactorTemperatureColors() {
        let scene = makeReactorScene()
        let cases: [(Int, SKColor)] = [
            (500, .green), (749, .green), (750, .yellow), (999, .yellow),
            (1000, .red), (1199, .red), (1200, .purple), (1201, .purple),
            (1199, .red), (500, .green)
        ]
        for (temperature, expected) in cases {
            scene.reactTemp = temperature
            scene.reactorStatus()
            XCTAssertEqual(scene.reactor?.color, expected, "Reactor at \(temperature) C")
        }
    }

    func testCoolingSystemTemperatureColors() {
        let scene = makeReactorScene()
        scene.heat_exchange = SKSpriteNode()
        scene.cooling_tower = SKSpriteNode()
        let cases: [(Int, SKColor)] = [
            (50, .green), (299, .green), (300, .yellow), (549, .yellow),
            (550, .red), (799, .red), (800, .purple), (801, .purple),
            (799, .red), (50, .green)
        ]
        for (temperature, expected) in cases {
            scene.heatExc = temperature
            scene.coolTwr = temperature
            scene.heatExchStatus()
            scene.coolTwrStatus()
            XCTAssertEqual(scene.heat_exchange?.color, expected, "Heat exchanger at \(temperature) C")
            XCTAssertEqual(scene.cooling_tower?.color, expected, "Cooling tower at \(temperature) C")
        }
    }

    func testZeroFlowHeatingStopsAtMaximum() {
        let scene = makeReactorScene()
        scene.reactTemp = scene.reactMax - 5
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, scene.reactMax)
        XCTAssertEqual(scene.reactor?.color, SKColor.purple)
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, scene.reactMax)
    }

    func testZeroFlowCooldown() {
        let scene = makeReactorScene()
        scene.reactorPosition = 0
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, 790)

        scene.reactorPosition = 50
        scene.fuelAvailable = 0
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, 780)

        scene.reactTemp = 505
        scene.reactorRate()
        XCTAssertEqual(scene.reactTemp, 500)
    }

    func testFuelDepletesEverySevenTicksAndStaysEmpty() {
        let scene = makeReactorScene()
        for percent in (1...100).reversed() {
            for _ in 0..<6 {
                scene.fuelTempAdjust()
                XCTAssertEqual(scene.fuelAvailable, Float(percent) / 100)
            }
            scene.fuelTempAdjust()
            XCTAssertEqual(scene.fuelAvailable, Float(percent - 1) / 100)
        }
        for _ in 0..<14 {
            scene.fuelTempAdjust()
            XCTAssertEqual(scene.fuelAvailable, 0)
        }
    }

    func testPartialFuelBurnStopsAtZero() {
        let scene = makeReactorScene()
        scene.fuelAvailable = 0.005
        scene.fuelCount = 6
        scene.fuelTempAdjust()
        XCTAssertEqual(scene.fuelAvailable, 0)
    }

    func testTurbineUsesNewHeatOnTheSameTick() {
        let scene = makeReactorScene()
        scene.reactTemp = 500
        scene.primaryFlow = 100
        scene.priTemp = 250
        scene.heatExc = 50
        scene.tempMatch()
        XCTAssertEqual(scene.heatExc, 375)
        XCTAssertEqual(scene.turbineSpin, 28_125)
        XCTAssertEqual(scene.currentPower, 9_375_000)

        scene.reactorPosition = 0
        scene.primaryFlow = 0
        scene.priTemp = 0
        scene.tempMatch()
        XCTAssertEqual(scene.heatExc, 50)
        XCTAssertEqual(scene.turbineSpin, 28_115)
    }

    func testMissingAndMistypedNodesDoNotBlockValidLabels() {
        let scene = GameScene(size: CGSize(width: 100, height: 100))
        let wrongType = SKSpriteNode()
        wrongType.name = "turbine_Rpm"
        scene.addChild(wrongType)
        let label = SKLabelNode()
        label.name = "reactor_Temp"
        scene.addChild(label)

        scene.bindSceneNodes()
        scene.tempMatch()
        scene.update(0)
        XCTAssertNil(scene.turbineRpmLabel)
        XCTAssertNil(scene.reactor)
        XCTAssertEqual(label.text, "500°C")
    }

    func testPowerTracksEachRPMAboveGeneratorCutoff() {
        let scene = makeReactorScene()
        let cases: [(Int, Double)] = [
            (0, 0), (200, 0), (201, 67_000), (202, 67_333.3333333333),
            (1_800, 600_000), (3_600, 1_200_000)
        ]
        for (rpm, watts) in cases {
            scene.turbineSpin = rpm
            XCTAssertLessThan(abs(scene.currentPower - watts), 0.000001)
        }
    }

    func testPowerFallsAsTurbineCoastsThroughCutoff() {
        let scene = makeReactorScene()
        scene.heatExc = 100
        scene.turbineSpin = 220
        XCTAssertLessThan(abs(scene.currentPower - 73_333.3333333333), 0.000001)
        scene.turbineSpinRate()
        XCTAssertEqual(scene.currentPower, 70_000)
        scene.turbineSpinRate()
        XCTAssertEqual(scene.currentPower, 0)
    }

    func testPerformanceExample() {
        // This is an example of a performance test case.
        self.measure {
            // Put the code you want to measure the time of here.
        }
    }
    
}
