#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rational
    import Sound
    import Testing
    import Transcript_Dictation

    extension Allocations {
        @Test
        func `Pieces of a sound with one silence`() throws {
            let burst = [Float](repeating: 0.3, count: 200) + [Float](repeating: 0, count: 500) + [Float](repeating: 0.3, count: 200)
            let sound = try Signal(rate: Rate(1000), channels: [burst])
            Self.record("Transcript.Dictation.pieces(of:)", expected: 1077) {
                Benchmark.consume(Transcript.Dictation.pieces(of: sound))
            }
        }
    }
#endif
