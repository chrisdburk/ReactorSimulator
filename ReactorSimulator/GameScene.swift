//
//  GameScene.swift
//  ReactorSimulator
//
//  Created by Christian Burkhart on 7/5/16.
//  Copyright (c) 2016 Christian Burkhart. All rights reserved.
//

import SpriteKit

class GameScene: SKScene {
    var reactorPositionLabel:SKLabelNode?
    var primaryFlowLabel:SKLabelNode?
    var secondaryFlowLabel:SKLabelNode?
    var reactorTempLabel:SKLabelNode?
    var primaryTempLabel:SKLabelNode?
    var secondaryTempLabel:SKLabelNode?
    var turbineRpmLabel:SKLabelNode?
    var reactor:SKSpriteNode?
    var cooling_tower:SKSpriteNode?
    var heat_exchange:SKSpriteNode?
    var reactorPosition:Float = 0
    var primaryFlow:Float = 0
    var secondaryFlow:Float = 0
    var reactTemp:Int = 0
    var reactMax:Int = 1200
    var reactTarget:Float = 0.0
    var reactTempRate:Float = 0.0
    var priTempRate:Float = 0.0
    var secTempRate:Float = 0.0
    var turbineRate:Int = 0
    var priTemp:Int = 0
    var heatExc:Int = 50
    var priTarget:Float = 0.0
    var priMax:Int = 250
    var secTemp:Int = 0
    var coolTwr:Int = 50
    var secMax:Int = 250
    var secTarget:Float = 0.0
    var turbineSpin:Int = 0
    var turbineTarget:Int = 0
    var fuelAvailable:Float = 1.00
    private let powerLabel = SKLabelNode()

    // Generator output in watts, at 20,000 joules per revolution.
    var currentPower: Double {
        guard turbineSpin > 200 else { return 0 }
        return Double(turbineSpin) * 20_000.0 / 60.0
    }
    var fuelCount:Int = 0
    var tempCount:Int = 3
    
    private func sceneNode<T: SKNode>(_ name: String) -> T? {
        guard let node = childNode(withName: name) as? T else {
            print("GameScene: missing or invalid \(name), expected \(T.self)")
            return nil
        }
        return node
    }

    func bindSceneNodes() {
        reactorPositionLabel = sceneNode("Reactor_Position")
        primaryFlowLabel = sceneNode("Primary_Flow")
        secondaryFlowLabel = sceneNode("Secondary_Flow")
        reactorTempLabel = sceneNode("reactor_Temp")
        primaryTempLabel = sceneNode("primary_Temp")
        secondaryTempLabel = sceneNode("secondary_Temp")
        turbineRpmLabel = sceneNode("turbine_Rpm")
        reactor = sceneNode("Reactor")
        cooling_tower = sceneNode("Cooling_Tower")
        heat_exchange = sceneNode("Heat_Exchange")
    }

    override func didMove(to view: SKView) {
        bindSceneNodes()
        refreshLabels()
        configurePowerLabel()

        let action = SKAction.sequence([SKAction.run(tempMatch), SKAction.wait(forDuration: 1.0)])
        run(SKAction.repeatForever(action), withKey: "simulation")
    }

    private func configurePowerLabel() {
        guard let turbineRpmLabel = self.turbineRpmLabel else { return }
        powerLabel.fontName = turbineRpmLabel.fontName
        powerLabel.fontSize = turbineRpmLabel.fontSize
        powerLabel.fontColor = turbineRpmLabel.fontColor
        powerLabel.horizontalAlignmentMode = .right
        powerLabel.position = CGPoint(x: turbineRpmLabel.position.x + 150,
                                      y: turbineRpmLabel.position.y - 110)
        if powerLabel.parent == nil {
            addChild(powerLabel)
        }
    }
    
    func tempMatch(){
        reactorRate()
        priCoolantRate()
        secCoolantRate()
        heatExchRate()
        coolTwrRate()
        turbineSpinRate()
        powerLabel.text = String(format: "Power  %.3f kW", currentPower / 1000)
        fuelTempAdjust()
        
    }
    
    func reactorRate(){
        if reactorPosition == 0 || (primaryFlow == 0 && fuelAvailable <= 0) {
            reactTarget = 500
            reactTempRate = 10
            reactTemp -= Int(reactTempRate)
        } else if primaryFlow == 0 {
            // Without circulation, heat at the maximum rate up to reactMax.
            reactTarget = Float(reactMax)
            reactTempRate = Float(min(20, max(0, reactMax - reactTemp)))
            reactTemp += Int(reactTempRate)
        }
        if(primaryFlow != 0){
            reactTarget = (reactorPosition*(1000/primaryFlow))
            reactTarget *= fuelAvailable
            
            if reactTarget > Float(reactTemp) {
                reactTempRate = ((reactTarget - Float(reactTemp))/50) + 1
                if reactTempRate > 20 {
                    reactTempRate = 20
                }
                reactTemp += Int(reactTempRate)
            }
            if reactTarget < Float(reactTemp) {
                reactTempRate = ((Float(reactTemp) - reactTarget)/50) + 1
                if reactTempRate > 20 {
                    reactTempRate = 20
                }
                reactTemp -= Int(reactTempRate)
            }
        }
        if(reactTemp < 500){
            reactTemp = 500
        }
        reactorStatus()
    }
    
    private func temperatureColor(_ temperature: Int, yellow: Int, red: Int, critical: Int) -> SKColor {
        if temperature >= critical { return .purple }
        if temperature >= red { return .red }
        if temperature >= yellow { return .yellow }
        return .green
    }

    func reactorStatus() {
        reactor?.color = temperatureColor(reactTemp, yellow: 750, red: 1000, critical: reactMax)
    }
    
    func priCoolantRate(){
        priTarget = (primaryFlow * (Float(priMax)/100))
        if Int(priTarget) > priTemp {
            priTempRate = ((priTarget - Float(priTemp))/25)+1
            priTemp += Int(priTempRate)
        }
        if Int(priTarget) < priTemp {
            priTempRate = ((Float(priTemp) - priTarget)/25)+1
            priTemp -= Int(priTempRate)
        }
    }
    
    func heatExchRate(){
        heatExc = Int((0.5 * Double(reactTemp-500))) + Int((1.5 * Double(priTemp)))
        if heatExc < 50 {
            heatExc = 50
        }
        heatExchStatus()
    }
    
    private func coolingSystemColor(_ temperature: Int) -> SKColor {
        return temperatureColor(temperature, yellow: 300, red: 550, critical: 800)
    }

    func heatExchStatus() {
        heat_exchange?.color = coolingSystemColor(heatExc)
    }
    
    func secCoolantRate(){
        secTarget = (secondaryFlow * (Float(secMax)/100))
        if Int(secTarget) > secTemp {
            secTempRate = ((secTarget - Float(secTemp))/25)+1
            secTemp += Int(secTempRate)
        }
        if Int(secTarget) < secTemp {
            secTempRate = ((Float(secTemp) - secTarget)/25)+1
            secTemp -= Int(secTempRate)
        }
    }
    
    func coolTwrRate(){
        coolTwr = Int((0.5 * Double(heatExc)) + (1.0 * Double(secTemp)))
        if coolTwr < 50 {
            coolTwr = 50
        }
        coolTwrStatus()
    }
    
    func coolTwrStatus() {
        cooling_tower?.color = coolingSystemColor(coolTwr)
    }
    
    func turbineSpinRate(){
        if heatExc > 100 {
            turbineTarget = Int(0.3 * (Float(heatExc * priTemp)))
            if turbineSpin < turbineTarget {
                turbineRate = turbineTarget - turbineSpin
                turbineSpin += turbineRate
            }
            if turbineSpin > turbineTarget{
                turbineRate = turbineSpin - turbineTarget
                turbineSpin -= turbineRate
            }
        }
        else{
            turbineTarget = 0
            turbineRate = 10
            turbineSpin = max(turbineTarget, turbineSpin - turbineRate)
        }
    }
    func fuelTempAdjust(){
        if fuelCount == 6{
            // Count whole percentage points so Float rounding cannot leave residual fuel.
            let percent = Int((fuelAvailable * 100).rounded())
            fuelAvailable = Float(max(0, percent - 1)) / 100
            fuelCount = 0
        }
        else{
            fuelCount += 1
        }
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let touchedNode = atPoint(touch.location(in: self))
        
        if let name = touchedNode.name
        {
            if(name == "reactorDecrease"){
                if reactorPosition > 0 {
                    reactorPosition = reactorPosition - 1
                    tempCount = 3
                }
            }
            if(name == "reactorIncrease"){
                if reactorPosition < 100 {
                    reactorPosition = reactorPosition + 1
                    tempCount = 3
                }
            }
            if(name == "priFlowDecrease"){
                if primaryFlow > 0 {
                    primaryFlow = primaryFlow - 1
                    tempCount = 3
                }
            }
            if(name == "priFlowIncrease"){
                if primaryFlow < 100 {
                    primaryFlow = primaryFlow + 1
                    tempCount = 3
                }
            }
            if(name == "secFlowDecrease"){
                if secondaryFlow > 0 {
                    secondaryFlow = secondaryFlow - 1
                    tempCount = 3
                }
            }
            if(name == "secFlowIncrease"){
                if secondaryFlow < 100 {
                    secondaryFlow = secondaryFlow + 1
                    tempCount = 3
                }
            }
        }
    }
    
    override func update(_ currentTime: TimeInterval) {
        refreshLabels()
    }

    private func refreshLabels() {
        reactorPositionLabel?.text = (String(Int(reactorPosition))) + "%"
        primaryFlowLabel?.text = (String(Int(primaryFlow))) + "%"
        secondaryFlowLabel?.text = (String(Int(secondaryFlow))) + "%"
        reactorTempLabel?.text = (String(reactTemp)) + "\u{00B0}" + "C"
        primaryTempLabel?.text = (String(heatExc)) + "\u{00B0}" + "C"
        secondaryTempLabel?.text = (String(coolTwr)) + "\u{00B0}" + "C"
        turbineRpmLabel?.text = (String(turbineSpin)) + " RPM"
    }
}
