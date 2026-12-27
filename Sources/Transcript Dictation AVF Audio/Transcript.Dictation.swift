#if canImport(AVFAudio)
    package import AVFAudio
    import Ownership
    package import Rational
    package import Sound
    package import Transcript
    package import Transcript_Dictation

    extension Transcript.Dictation {
        package static func buffer(
            of sound: Signal<Float>,
            over piece: Range<Rational>,
            in best: (AVAudioFormat) async -> AVAudioFormat?
        ) async throws(Transcript.Dictation.Error) -> AVAudioPCMBuffer {
            let hertz = sound.rate.frequency.approximation(as: Double.self)
            let channels = AVAudioChannelCount(Int(bitPattern: sound.channels))
            guard let format = AVAudioFormat(standardFormatWithSampleRate: hertz, channels: channels) else {
                throw .unreadable("no format of \(channels) channels at \(hertz) Hz")
            }
            guard let best = await best(format), best != format else {
                return try laid(sound, over: piece)
            }
            let buffer = try laid(sound, over: piece)
            let capacity = AVAudioFrameCount((Double(buffer.frameLength) * best.sampleRate / hertz).rounded(.up)) + 64
            guard
                let converter = AVAudioConverter(from: format, to: best),
                let output = AVAudioPCMBuffer(pcmFormat: best, frameCapacity: capacity)
            else { throw .unreadable("no conversion to \(best)") }
            converter.downmix = true
            let left = Ownership.Latch(buffer)
            let status = unsafe converter.convert(to: output, error: nil) { _, state in
                let next = left.take()
                unsafe state.pointee = next == nil ? .endOfStream : .haveData
                return next
            }
            guard status != .error else {
                throw .unreadable("conversion to \(best) failed")
            }
            return output
        }

        static func laid(_ sound: Signal<Float>, over piece: Range<Rational>) throws(Transcript.Dictation.Error) -> sending AVAudioPCMBuffer {
            let hertz = sound.rate.frequency.approximation(as: Double.self)
            let channels = Int(bitPattern: sound.channels)
            let ticks = sound.samples.count / max(1, channels)
            let first = min(ticks, Int((piece.lowerBound.approximation(as: Double.self) * hertz).rounded()))
            let end = min(ticks, Int((piece.upperBound.approximation(as: Double.self) * hertz).rounded()))
            guard
                let format = AVAudioFormat(standardFormatWithSampleRate: hertz, channels: AVAudioChannelCount(channels)),
                let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(1, end - first))),
                let data = unsafe buffer.floatChannelData
            else { throw .unreadable("a piece could not be laid in a buffer") }
            buffer.frameLength = AVAudioFrameCount(end - first)
            let samples = sound.samples
            for tick in (first..<end) {
                for channel in (0..<channels) {
                    unsafe data[channel][tick - first] = samples[tick * channels + channel]
                }
            }
            return buffer
        }
    }
#endif
