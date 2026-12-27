#if canImport(AVFAudio)
    import AVFAudio
    import Rational
    import Sound
    import Testing
    import Transcript_Dictation
    import Transcript_Dictation_AVF_Audio

    @Suite struct `Buffer Tests` {
        static let sound: Signal<Float> = {
            do {
                return try Signal(rate: Rate(48_000), channels: [[Float](repeating: 0.25, count: 96_000), [Float](repeating: 0.25, count: 96_000)])
            } catch {
                preconditionFailure("two channels of one length are a sound: \(error)")
            }
        }()

        @Test func `a piece is laid in a buffer of the sound's own format`() async throws {
            let buffer = try await Transcript.Dictation.buffer(of: Self.sound, over: Rational(1)..<Rational(2)) { $0 }
            #expect(buffer.format.sampleRate == 48_000)
            #expect(buffer.format.channelCount == 2)
            #expect(buffer.frameLength == 48_000)
        }

        @Test func `a piece is converted whole to another rate and one channel, and only once`() async throws {
            let buffer = try await Transcript.Dictation.buffer(of: Self.sound, over: Rational(0)..<Rational(1)) { _ in
                AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)
            }
            #expect(buffer.format.sampleRate == 16_000)
            #expect(buffer.format.channelCount == 1)
            #expect((15_900...16_064).contains(buffer.frameLength))
        }
    }
#endif
