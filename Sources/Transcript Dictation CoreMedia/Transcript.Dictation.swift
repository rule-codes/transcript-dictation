#if canImport(CoreMedia)
    package import CoreMedia
    package import Rational
    import Transcript
    package import Transcript_Dictation

    extension Transcript.Dictation {
        package static func seconds(of range: CMTimeRange) -> (start: Rational, end: Rational)? {
            guard let start = seconds(range.start), let end = seconds(range.end) else { return nil }
            return (start, end)
        }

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
