#if canImport(CoreMedia)
    package import CoreMedia
    package import Rational
    package import Transcript
    package import Transcript_Dictation

    extension Transcript.Dictation {
        /// The start and the end of a time range as exact seconds, or `nil` when either is not a number.
        package static func seconds(of range: CMTimeRange) -> (start: Rational, end: Rational)? {
            guard let start = seconds(range.start), let end = seconds(range.end) else { return nil }
            return (start, end)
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
