//
//  .swift
//  FAC_650x
//
//  Created by Mike Hall on 06/03/2025.
//

import Foundation
import FAC_Common

open class FAC_6502: LoggingDelegate {
    public var clockCyclesPerFrame = Int(1.108 * BASE_CPU_CLOCK_SPEED) // For PAL Vic20 (1.108Mhz)
    
//    public var rom:[[UInt8]] = []
//    public var ram:[[UInt8]] = [Array(repeating: 0x00, count: 0x10000)]
    
    public let ram = RAM()
    
    public var shouldLog = false
    
    var loggingService = LoggingService.shared
    // Accumilator
    public var A: UInt8 = 0x00
    // Flags
    public var P: UInt8 = 0x00     //   NV-BDIZC
    
    var opCode: UInt8 = 0x00
    var oldPC: UInt16 = 0x00
    
    let carry: Int = 0
    let zero: Int = 1
    let interupt: Int = 2
    let decimal: Int = 3
    let brk: Int = 4
    let five: Int = 5
    let overflow: Int = 6
    let negative: Int = 7
    
    // Control Registers
    public var PC: UInt16 = 0x00
    public var S: UInt8 = 0xFF
    // Index Registers
    public var X: UInt8 = 0x00
    public var Y: UInt8 = 0x00
    
    public var cycleCount = 0

    // Interrupt lines driven through the `CPU` protocol (XCM-01).
    public var irqPending = false
    public var nmiPending = false
    
    public var processorSpeed: ProcessorSpeed = .standard
    
    /// Set by the app when the app enters background (scenePhase != .active).
    /// The emulation loop idles at ~1 FPS and stops rendering while true.
    public var isAppInBackground = false
    
    public var shouldProcess = false

    /// The machine this CPU runs in (LIB-02). Weak: the machine owns the CPU.
    public weak var machine: (any M6502Machine)?

    var frameCompleted = false
    /// Deadline-based pacing; see FramePacer.
    var pacer = FramePacer(period: 0.02, now: Date().timeIntervalSince1970)
    
    /// Rolling fps average, shared with the Z80 core (FAK-36 / LIB-04).
    public var frameRateCounter = FrameRateCounter()
    public var fpsValue = 0
    
    public init() {
    }
    
//    public func startProcess() {
//        Task {
//            await process()
//        }
//    }
    
    public func setProcessorSpeed(mhz: Double) async {
        clockCyclesPerFrame = Int(mhz * BASE_CPU_CLOCK_SPEED)
    }
    
    public func resetProcessor() async {
        A = 0x00
        P = 0x00
        X = 0x00
        Y = 0x00
        S = 0xFF
        await ram.reset()
    }
    
    public func logOut() {
        print("Actual values:\nPC: \(PC.toLog())\nS: \(S.toLog())\nA: \(A.toLog())\nP: \(P.toLog())\nX: \(X.toLog())\nY: \(Y.toLog())")
    }
    
    public func fps() async -> Int {
        if let value = frameRateCounter.tick() {
            fpsValue = value
        }
        return fpsValue
    }
    
    public func display() async {
        if let machine {
            await machine.display()
        } else {
            await fps()
        }
    }
    
    
    public func memoryWrite(to: UInt16, value: UInt8) async {
        if let machine {
            await machine.memoryWrite(to: to, value: value)
        } else {
            await internalMemoryWrite(to: to, value: value)
        }
    }
    
    
    public func memoryRead(from: UInt16) async -> UInt8 {
        if let machine {
            return await machine.memoryRead(from: from)
        }
        return await internalMemoryRead(from: from)
    }
    
    public func logAsPrint(_ l: String) {
        if shouldLog {
        //      print(l)
        }
    }
    
    public func handleInterupt() async {
        await machine?.handleInterupt()
    }
    
    public func preProcess() async {
        await machine?.preProcess()
    }
    
    public func postProcess() async {
        await machine?.postProcess()
    }
    
}
