import Rational
import Sound
import Testing
import Transcript_Dictation

@Suite struct `Dictation Tests` {
    @Test func `a long sound is heard in pieces within the longest, cut in its silences, that cover it`() throws {
        let burst = [Float](repeating: 0.3, count: 2000) + [Float](repeating: 0, count: 500)
        let sound = try Signal(rate: Rate(1000), channels: [Array(Array(repeating: burst, count: 10).joined())])
        let pieces = Transcript.Dictation.pieces(of: sound)
        #expect(pieces.first?.lowerBound == .zero)
        #expect(pieces.last?.upperBound == sound.duration)
        #expect(zip(pieces, pieces.dropFirst()).allSatisfy { $0.upperBound == $1.lowerBound })
        #expect(pieces.allSatisfy { $0.upperBound - $0.lowerBound <= Transcript.Dictation.longest })
        #expect(pieces.count == 4)
    }

    @Test func `a sound with no silence is one piece`() throws {
        let sound = try Signal(rate: Rate(1000), channels: [[Float](repeating: 0.3, count: 20_000)])
        #expect(Transcript.Dictation.pieces(of: sound) == [Rational.zero..<Rational(20)])
    }
}
