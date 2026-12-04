//
//  6502+CPU.swift
//  FAC_6502
//
//  The shared CPU surface (XCM-01).
//

import Foundation
import FAC_Common

extension FAC_6502: CPU {

    public var bus: CPUBus { ram }

    public var programCounter: UInt16 {
        get { PC }
        set { PC = newValue }
    }

    public func reset() async {
        await resetProcessor()
    }

    /// Services a pending NMI/IRQ, then executes one instruction.
    @discardableResult
    public func executeInstruction() async -> Int {
        await servicePendingInterrupt()
        let before = cycleCount
        await fetchAndExecute()
        return cycleCount >= before ? cycleCount - before : cycleCount
    }

    public func assertIRQ() {
        irqPending = true
    }

    public func assertNMI() {
        nmiPending = true
    }
}

extension FAC_6502 {

    /// NMI wins over IRQ; a masked IRQ stays pending until an instruction
    /// clears the I flag, exactly as the line behaves.
    func servicePendingInterrupt() async {
        let vector: UInt16
        if nmiPending {
            nmiPending = false
            vector = 0xFFFA
        } else if irqPending, !P.isSet(bit: interupt) {
            irqPending = false
            vector = 0xFFFE
        } else {
            return
        }

        await pushByte(UInt8(PC >> 8))
        await pushByte(UInt8(PC & 0xFF))
        // Interrupt entry pushes P with B clear and I set.
        P = P.clear(bit: brk).set(bit: interupt)
        await pushByte(P)

        let low = await internalMemoryRead(from: vector)
        let high = await internalMemoryRead(from: vector &+ 1)
        PC = UInt16(low) | (UInt16(high) << 8)
    }

    private func pushByte(_ value: UInt8) async {
        await internalMemoryWrite(to: 0x0100 | UInt16(S), value: value)
        S = S &- 1
    }
}
