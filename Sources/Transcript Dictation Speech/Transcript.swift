#if Speech && canImport(Speech) && canImport(AVFAudio)
    public import Path
    public import IETF_RFC_5646
    public import Sound_AVFoundation
    import Speech
    public import Transcript
    public import Transcript_Dictation

    extension Transcript {
        public init(dictating path: Path, in language: IETF.RFC.`5646`.Tag, expecting: [Swift.String] = []) async throws(Transcript.Dictation.Error) {
            let rate: Rate
            do throws(Rate.Error) {
                rate = try Rate(16000)
            } catch {
                throw .unreadable("\(error)")
            }
            let sound: Signal<Float>
            do throws(Sound.Decoding.Error) {
                sound = try Signal(decoding: path, rate: rate)
            } catch {
                throw .unreadable("\(error)")
            }
            try await self.init(dictating: sound, in: language, expecting: expecting)
        }

        public init(dictating sound: Signal<Float>, in language: IETF.RFC.`5646`.Tag, expecting: [Swift.String] = []) async throws(Transcript.Dictation.Error) {
            guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: language.value)) else {
                throw .language(language.value)
            }
            var words: [Transcript.Word] = []
            for piece in Transcript.Dictation.pieces(of: sound) {
                words += try await Transcript.Dictation.words(in: sound, over: piece, locale: locale, expecting: expecting)
            }
            self.init(words)
        }
    }
#endif
