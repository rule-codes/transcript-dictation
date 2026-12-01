public import Rational
public import Sound
public import Transcript

extension Transcript {
    /// A recording heard on the device by the system's dictation.
    public enum Dictation {}
}

extension Transcript.Dictation {
    /// The longest piece the dictation is handed where a silence allows: 9 seconds.
    ///
    /// Measured on macOS 27.2 with nl-NL: on a minute of read Dutch the dictation returned no words without an
    /// error, and a 14-second piece of it failed with `RecogFailed`; over 30 pieces of up to 9 seconds cut in
    /// silences, every one was heard.
    public static let longest = Rational(9)

    /// The pieces a sound is heard in, in order and together the whole sound.
    ///
    /// The sound is cut in the middle of each of its silences under −40 dBFS longer than a quarter of a second
    /// (`silences(below:longerThan:)` of swift-sound), and neighbouring stretches are joined while a piece
    /// stays within `longest`. A stretch with no such silence for longer than `longest` stays one piece.
    public static func pieces(of sound: Signal<Float>) -> [Range<Rational>] {
        let quarter: Rational
        do throws(Rational.Error) {
            quarter = try Rational(numerator: 1, denominator: 4)
        } catch {
            quarter = .half
        }
        let cuts = sound.silences(longerThan: quarter).map { ($0.lowerBound + $0.upperBound) * .half }
        var pieces: [Range<Rational>] = []
        var start = Rational.zero
        var last = Rational.zero
        for cut in cuts + [sound.duration] {
            if cut - start > longest, last > start {
                pieces.append(start..<last)
                start = last
            }
            last = cut
        }
        if sound.duration > start { pieces.append(start..<sound.duration) }
        return pieces
    }
}
