# transcript-dictation

Use this package when a recording must be heard as timed words on the device, with nothing sent off it.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/transcript-dictation", branch: "main")`
- `.product(name: "Transcript Dictation", package: "transcript-dictation")`
- `.product(name: "Transcript Dictation Speech", package: "transcript-dictation")`, which needs `traits: ["Speech"]` on the `.package` line

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Transcript Dictation` (library)
- `Transcript Dictation Speech` (library)

## Traits

- `Speech`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Transcript_Dictation

- `Transcript.Dictation` (enum)
- `Transcript.Dictation.Error` (enum)
