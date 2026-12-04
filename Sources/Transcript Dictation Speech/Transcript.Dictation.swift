#if Speech && canImport(Speech) && canImport(AVFAudio)
    import Rational
    import Sound
    import Speech
    import Transcript
    import Transcript_Dictation
    import Transcript_Dictation_AVF_Audio
    import Transcript_Dictation_CoreMedia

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
                let buffer = try await Self.buffer(of: sound, over: piece) { format in
                    await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module], considering: format)
                }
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
                guard let range = run.audioTimeRange, let span = seconds(of: range) else { continue }
                if piece.first?.isWhitespace == true { flush() }
                let confidence = run.transcriptionConfidence
                if var word = pending {
                    word.text += piece
                    word.end = span.end
                    word.confidence = [word.confidence, confidence].compactMap(\.self).min()
                    pending = word
                } else {
                    pending = (piece, span.start, span.end, confidence)
                }
                if piece.last?.isWhitespace == true { flush() }
            }
            flush()
            return words
        }
    }
#endif
