#if canImport(AVFAudio)
    package import AVFAudio
    package import Rational
    package import Sound
    package import Transcript
    package import Transcript_Dictation

    extension Transcript.Dictation {
        /// One piece of a sound as a buffer in the format that `best` gives for the piece's own format: the piece's
        /// own buffer when `best` gives no format or that same format, and else the piece converted to it.
        package static func buffer(
            of sound: Signal<Float>,
            over piece: Range<Rational>,
            in best: (AVAudioFormat) async -> AVAudioFormat?
        ) async throws(Transcript.Dictation.Error) -> AVAudioPCMBuffer {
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
            (first..<end).forEach { tick in
                (0..<channels).forEach { channel in
                    unsafe data[channel][tick - first] = samples[tick * channels + channel]
                }
            }
            guard let best = await best(format), best != format else {
                return buffer
            }
            let capacity = AVAudioFrameCount((Double(buffer.frameLength) * best.sampleRate / hertz).rounded(.up)) + 64
            guard
                let converter = AVAudioConverter(from: format, to: best),
                let output = AVAudioPCMBuffer(pcmFormat: best, frameCapacity: capacity)
            else { throw .unreadable("no conversion to \(best)") }
            converter.downmix = true
            // WHY: the piece is handed over once and the stream then ends, so the converter may change its rate too.
            nonisolated(unsafe) var left: AVAudioPCMBuffer? = buffer
            let status = unsafe converter.convert(to: output, error: nil) { _, state in
                defer { unsafe left = nil }
                unsafe state.pointee = unsafe left == nil ? .endOfStream : .haveData
                return unsafe left
            }
            guard status != .error else {
                throw .unreadable("conversion to \(best) failed")
            }
            return output
        }
    }
#endif
