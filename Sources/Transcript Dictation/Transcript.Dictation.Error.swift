public import Transcript

extension Transcript.Dictation {
    public enum Error: Swift.Error, Hashable {
        case language(Swift.String)
        case unreadable(Swift.String)
    }
}
