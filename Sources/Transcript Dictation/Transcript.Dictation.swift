public import Rational
public import Sound
public import Transcript

extension Transcript {
    public enum Dictation {}
}

extension Transcript.Dictation {
    public static let longest = Rational(9)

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
