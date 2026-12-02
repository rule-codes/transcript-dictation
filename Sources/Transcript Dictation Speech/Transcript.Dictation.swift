#if Speech && canImport(Speech) && canImport(AVFAudio)
    import AVFAudio
    import CoreMedia
    import Rational
    import Sound
    import Speech
    import Transcript
    import Transcript_Dictation

    extension Transcript.Dictation {
        /// The words heard in one piece of a sound, at their time in the sound.
        static func words(in sound: Signal<Float>, over piece: Range<Rational>, locale: Locale, expecting: [Swift.String]) async throws(Transcript.Dictation.Error) -> [Transcript.Word] {
            let module = DictationTranscriber(
                locale: locale,
                contentHints: [],
                transcriptionOptions: [],
                reportingOptions: [],
                attributeOptions: [.audioTimeRange, .transcriptionConfidence]
            )
            // swift-linter:disable:next do throws for typed catch
            // REASON: AssetInventory, AVAudioConverter and SpeechAnalyzer throw untyped; their errors become Error.unreadable.
            do {
                if let installation = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
                    try await installation.downloadAndInstall()
                }
                let buffer = try await Self.buffer(of: sound, over: piece, for: module)
                let analyzer = SpeechAnalyzer(modules: [module])
                let context = AnalysisContext()
                context.contextualStrings[.general] = expecting
                try await analyzer.setContext(context)
                let collecting = Task {
                    var words: [Transcript.Word] = []
                    for try await result in module.results where result.isFinal {
                        words += Self.words(in: result.text, after: piece.lowerBound)
                    }
                    return words
                }
                let (input, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
                continuation.yield(AnalyzerInput(buffer: buffer))
                continuation.finish()
                if let last = try await analyzer.analyzeSequence(input) {
                    try await analyzer.finalizeAndFinish(through: last)
                } else {
                    await analyzer.cancelAndFinishNow()
                }
                return try await collecting.value
            } catch {
                throw .unreadable("\(piece.lowerBound.approximation(as: Double.self)) s: \(error)")
            }
        }

        /// One piece of a sound as a buffer in the format the dictation hears best.
        static func buffer(of sound: Signal<Float>, over piece: Range<Rational>, for module: DictationTranscriber) async throws(Transcript.Dictation.Error) -> AVAudioPCMBuffer {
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
            guard let best = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module], considering: format), best != format else {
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
            var failure: NSError?
            let status = unsafe converter.convert(to: output, error: &failure) { _, state in
                defer { unsafe left = nil }
                unsafe state.pointee = unsafe left == nil ? .endOfStream : .haveData
                return unsafe left
            }
            guard status != .error, failure == nil else {
                throw .unreadable("conversion to \(best) failed: \(failure.map { "\($0)" } ?? "no reason given")")
            }
            return output
        }

        /// The words of a result, `offset` seconds later: runs joined up to whitespace, each spanning its first
        /// run's start to its last run's end, as sure as its least sure run. Runs with no time are left out.
        static func words(in text: AttributedString, after offset: Rational) -> [Transcript.Word] {
            var words: [Transcript.Word] = []
            var pending: (text: Swift.String, start: Rational, end: Rational, confidence: Double?)?
            func flush() {
                if let word = pending {
                    let trimmed = Swift.String(word.text.filter { !$0.isWhitespace })
                    if !trimmed.isEmpty {
                        let span = (offset + word.start)..<(offset + max(word.start, word.end))
                        words.append(.init(trimmed, over: span, confidence: word.confidence.map { Interval.Unit(clamping: $0) }))
                    }
                }
                pending = nil
            }
            for run in text.runs {
                let piece = Swift.String(text[run.range].characters)
                guard let range = run.audioTimeRange, let start = seconds(range.start), let end = seconds(range.end) else { continue }
                if piece.first?.isWhitespace == true { flush() }
                let confidence = run.transcriptionConfidence
                if var word = pending {
                    word.text += piece
                    word.end = end
                    word.confidence = [word.confidence, confidence].compactMap(\.self).min()
                    pending = word
                } else {
                    pending = (piece, start, end, confidence)
                }
                if piece.last?.isWhitespace == true { flush() }
            }
            flush()
            return words
        }

        /// A time as exact seconds, or `nil` when it is not a number.
        static func seconds(_ time: CMTime) -> Rational? {
            guard time.isNumeric else { return nil }
            do throws(Rational.Error) {
                return try Rational(numerator: time.value, denominator: time.timescale)
            } catch {
                return nil
            }
        }
    }
#endif
