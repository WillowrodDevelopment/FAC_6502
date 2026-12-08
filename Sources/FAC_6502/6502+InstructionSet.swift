//
//  6502+InstructionSet.swift
//  FAC_6502
//
//  The 6502 as an InstructionSet (FAK-68 / DIS-14). The table is the 151
//  opcodes the emulator implements; the other 105 decode as nil (illegal).
//

import Foundation
import FAC_Common

public struct MOS6502InstructionSet: InstructionSet {
    public let id = "mos6502"
    public let space: AddressSpace

    public init(space: AddressSpace = .flat("vic20")) {
        self.space = space
    }

    private enum Mode {
        case implied, accumulator, immediate, relative
        case zeroPage, zeroPageX, zeroPageY
        case absolute, absoluteX, absoluteY
        case indirect, indirectX, indirectY

        var length: Int {
            switch self {
            case .implied, .accumulator: return 1
            case .immediate, .relative, .zeroPage, .zeroPageX, .zeroPageY,
                 .indirectX, .indirectY: return 2
            case .absolute, .absoluteX, .absoluteY, .indirect: return 3
            }
        }
    }

    public func decode(_ bytes: ArraySlice<UInt8>, at address: Address) -> DecodedInstruction? {
        guard let opcode = bytes.first, let entry = Self.table[Int(opcode)] else { return nil }
        let (mnemonic, mode) = entry
        let length = mode.length
        guard bytes.count >= length else { return nil }

        let base = bytes.startIndex
        let byte2 = length > 1 ? bytes[base + 1] : 0
        let byte3 = length > 2 ? bytes[base + 2] : 0
        let word = String(format: "$%02X%02X", byte3, byte2)
        let flow = Self.flow(for: mnemonic)
        var targets: [Address] = []
        let operand: String

        switch mode {
        case .implied:
            operand = ""
        case .accumulator:
            operand = " A"
        case .immediate:
            operand = String(format: " #$%02X", byte2)
        case .zeroPage:
            operand = String(format: " $%02X", byte2)
        case .zeroPageX:
            operand = String(format: " $%02X,X", byte2)
        case .zeroPageY:
            operand = String(format: " $%02X,Y", byte2)
        case .absolute:
            operand = " " + word
            targets = target(Int(byte2) | Int(byte3) << 8, flow: flow)
        case .absoluteX:
            operand = " \(word),X"
        case .absoluteY:
            operand = " \(word),Y"
        case .indirect:
            operand = " (\(word))"
            targets = target(Int(byte2) | Int(byte3) << 8, flow: flow)
        case .indirectX:
            operand = String(format: " ($%02X,X)", byte2)
        case .indirectY:
            operand = String(format: " ($%02X),Y", byte2)
        case .relative:
            let next = Int(address.offset) + 2
            let destination = (next + Int(Int8(bitPattern: byte2))) & 0xFFFF
            operand = String(format: " $%04X", destination)
            targets = target(destination, flow: flow)
        }

        return DecodedInstruction(mnemonic: mnemonic + operand, length: length,
                                  flow: flow, targets: targets)
    }

    private func target(_ offset: Int, flow: DecodedInstruction.Flow) -> [Address] {
        guard flow != .normal, flow != .stop else { return [] }
        return [Address(space: space.id, offset: UInt16(offset & 0xFFFF))]
    }

    private static func flow(for mnemonic: String) -> DecodedInstruction.Flow {
        switch mnemonic {
        case "RTS", "RTI", "BRK": return .stop
        case "JMP": return .jump
        case "JSR": return .call
        case "BPL", "BMI", "BVC", "BVS", "BCC", "BCS", "BNE", "BEQ": return .branch
        default: return .normal
        }
    }

    /// The opcodes the emulator implements, by opcode value.
    private static let table: [(mnemonic: String, mode: Mode)?] = [
        ("BRK", .implied),
        ("ORA", .indirectX),
        nil,
        nil,
        nil,
        ("ORA", .zeroPage),
        ("ASL", .zeroPage),
        nil,
        ("PHP", .implied),
        ("ORA", .immediate),
        ("ASL", .accumulator),
        nil,
        nil,
        ("ORA", .absolute),
        ("ASL", .absolute),
        nil,
        ("BPL", .relative),
        ("ORA", .indirectY),
        nil,
        nil,
        nil,
        ("ORA", .zeroPageX),
        ("ASL", .zeroPageX),
        nil,
        ("CLC", .implied),
        ("ORA", .absoluteY),
        nil,
        nil,
        nil,
        ("ORA", .absoluteX),
        ("ASL", .absoluteX),
        nil,
        ("JSR", .absolute),
        ("AND", .indirectX),
        nil,
        nil,
        ("BIT", .zeroPage),
        ("AND", .zeroPage),
        ("ROL", .zeroPage),
        nil,
        ("PLP", .implied),
        ("AND", .immediate),
        ("ROL", .accumulator),
        nil,
        ("BIT", .absolute),
        ("AND", .absolute),
        ("ROL", .absolute),
        nil,
        ("BMI", .relative),
        ("AND", .indirectY),
        nil,
        nil,
        nil,
        ("AND", .zeroPageX),
        ("ROL", .zeroPageX),
        nil,
        ("SEC", .implied),
        ("AND", .absoluteY),
        nil,
        nil,
        nil,
        ("AND", .absoluteX),
        ("ROL", .absoluteX),
        nil,
        ("RTI", .implied),
        ("EOR", .indirectX),
        nil,
        nil,
        nil,
        ("EOR", .zeroPage),
        ("LSR", .zeroPage),
        nil,
        ("PHA", .implied),
        ("EOR", .immediate),
        ("LSR", .accumulator),
        nil,
        ("JMP", .absolute),
        ("EOR", .absolute),
        ("LSR", .absolute),
        nil,
        ("BVC", .relative),
        ("EOR", .indirectY),
        nil,
        nil,
        nil,
        ("EOR", .zeroPageX),
        ("LSR", .zeroPageX),
        nil,
        ("CLI", .implied),
        ("EOR", .absoluteY),
        nil,
        nil,
        nil,
        ("EOR", .absoluteX),
        ("LSR", .absoluteX),
        nil,
        ("RTS", .implied),
        ("ADC", .indirectX),
        nil,
        nil,
        nil,
        ("ADC", .zeroPage),
        ("ROR", .zeroPage),
        nil,
        ("PLA", .implied),
        ("ADC", .immediate),
        ("ROR", .accumulator),
        nil,
        ("JMP", .indirect),
        ("ADC", .absolute),
        ("ROR", .absolute),
        nil,
        ("BVS", .relative),
        ("ADC", .indirectY),
        nil,
        nil,
        nil,
        ("ADC", .zeroPageX),
        ("ROR", .zeroPageX),
        nil,
        ("SEI", .implied),
        ("ADC", .absoluteY),
        nil,
        nil,
        nil,
        ("ADC", .absoluteX),
        ("ROR", .absoluteX),
        nil,
        nil,
        ("STA", .indirectX),
        nil,
        nil,
        ("STY", .zeroPage),
        ("STA", .zeroPage),
        ("STX", .zeroPage),
        nil,
        ("DEY", .implied),
        nil,
        ("TXA", .implied),
        nil,
        ("STY", .absolute),
        ("STA", .absolute),
        ("STX", .absolute),
        nil,
        ("BCC", .relative),
        ("STA", .indirectY),
        nil,
        nil,
        ("STY", .zeroPageX),
        ("STA", .zeroPageX),
        ("STX", .zeroPageY),
        nil,
        ("TYA", .implied),
        ("STA", .absoluteY),
        ("TXS", .implied),
        nil,
        nil,
        ("STA", .absoluteX),
        nil,
        nil,
        ("LDY", .immediate),
        ("LDA", .indirectX),
        ("LDX", .immediate),
        nil,
        ("LDY", .zeroPage),
        ("LDA", .zeroPage),
        ("LDX", .zeroPage),
        nil,
        ("TAY", .implied),
        ("LDA", .immediate),
        ("TAX", .implied),
        nil,
        ("LDY", .absolute),
        ("LDA", .absolute),
        ("LDX", .absolute),
        nil,
        ("BCS", .relative),
        ("LDA", .indirectY),
        nil,
        nil,
        ("LDY", .zeroPageX),
        ("LDA", .zeroPageX),
        ("LDX", .zeroPageY),
        nil,
        ("CLV", .implied),
        ("LDA", .absoluteY),
        ("TSX", .implied),
        nil,
        ("LDY", .absoluteX),
        ("LDA", .absoluteX),
        ("LDX", .absoluteY),
        nil,
        ("CPY", .immediate),
        ("CMP", .indirectX),
        nil,
        nil,
        ("CPY", .zeroPage),
        ("CMP", .zeroPage),
        ("DEC", .zeroPage),
        nil,
        ("INY", .implied),
        ("CMP", .immediate),
        ("DEX", .implied),
        nil,
        ("CPY", .absolute),
        ("CMP", .absolute),
        ("DEC", .absolute),
        nil,
        ("BNE", .relative),
        ("CMP", .indirectY),
        nil,
        nil,
        nil,
        ("CMP", .zeroPageX),
        ("DEC", .zeroPageX),
        nil,
        ("CLD", .implied),
        ("CMP", .absoluteY),
        nil,
        nil,
        nil,
        ("CMP", .absoluteX),
        ("DEC", .absoluteX),
        nil,
        ("CPX", .immediate),
        ("SBC", .indirectX),
        nil,
        nil,
        ("CPX", .zeroPage),
        ("SBC", .zeroPage),
        ("INC", .zeroPage),
        nil,
        ("INX", .implied),
        ("SBC", .immediate),
        ("NOP", .implied),
        nil,
        ("CPX", .absolute),
        ("SBC", .absolute),
        ("INC", .absolute),
        nil,
        ("BEQ", .relative),
        ("SBC", .indirectY),
        nil,
        nil,
        nil,
        ("SBC", .zeroPageX),
        ("INC", .zeroPageX),
        nil,
        ("SED", .implied),
        ("SBC", .absoluteY),
        nil,
        nil,
        nil,
        ("SBC", .absoluteX),
        ("INC", .absoluteX),
        nil,
    ]
}
