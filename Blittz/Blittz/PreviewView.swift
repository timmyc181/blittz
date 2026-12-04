import SwiftUI
import SwiftData

struct PreviewView<Content: View>: View {
    private let data: RoundPreviewData
    private let content: Content

    init(matched: Bool = false, requestsComplete: Bool = true, formCreated: Bool = true, @ViewBuilder content: (Round) -> Content) {
        do {
            data = try RoundPreviewData(matched: matched, requestsComplete: requestsComplete, formCreated: formCreated)
        } catch {
            preconditionFailure("Could not create preview data: \(error)")
        }
        self.content = content(data.round)
    }

    init(@ViewBuilder content: () -> Content) {
        self.init { _ in content() }
    }

    var body: some View {
        content.modelContainer(data.container)
    }
}

@MainActor
private struct RoundPreviewData {
    let container: ModelContainer
    let round: Round

    init(matched: Bool, requestsComplete: Bool, formCreated: Bool) throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Round.self, Match.self, Person.self, configurations: configuration)
        let context = container.mainContext
        round = Round(roundNumber: 1)
        if formCreated {
            round.requestFormURL = URL(string: "https://docs.google.com/forms/d/e/preview/viewform")
            round.requestSheetID = "preview"
        }
        context.insert(round)

        let roster = [
            ("Piper Kennedy", "Big", "Sophomore", "SampleProfile1", "Soccer, Music"),
            ("Chloe Shaw", "Little", "Freshman", "SampleProfile2", "Soccer, Hiking"),
            ("Olivia Morgan", "Big", "Junior", "SampleProfile3", "Art, Reading"),
            ("Ava Fields", "Big", "Junior", "SampleProfile4", "Running, Music"),
            ("Amelia Reed", "Little", "Sophomore", "SampleProfile5", "Art, Reading"),
            ("Lily Bloom", "Little", "Sophomore", "SampleProfile6", "Music, Running"),
            ("Emma Brooks", "Big", "Junior", "SampleProfile1", "Cooking, Swimming"),
            ("Sofia Hayes", "Little", "Freshman", "SampleProfile2", "Theater, Dance"),
            ("Grace Parker", "Big", "Sophomore", "SampleProfile3", "Dance, Theater"),
            ("Mia Collins", "Little", "Freshman", "SampleProfile4", "Photography"),
            ("Ella Bennett", "Big", "Junior", "SampleProfile5", "Photography, Hiking"),
            ("Zoe Mitchell", "Little", "Sophomore", "SampleProfile6", "Cooking")
        ]
        for (name, role, year, image, interests) in roster {
            let person = Person(name: name, year: year, imageName: image)
            person.role = role
            person.interests = interests
            context.insert(person)
        }
        try context.save()
        guard formCreated else { return }
        let people = try context.fetch(FetchDescriptor<Person>())
        let submissions = people.map { RequestSubmission(name: $0.requestLabel, choices: ["", "", ""]) }
        guard requestsComplete || matched else {
            try round.recordResponses(Array(submissions.prefix(4)), in: context)
            return
        }
        try round.saveRequestBallots(RequestBallots(submissions: submissions, roster: people), in: context)
        if matched, let message = try RoundMatching.generate(for: SubmittedRound(round, roster: people), in: context) {
            preconditionFailure(message)
        }
    }
}

#Preview {
    PreviewView {
        ContentView()
    }
}
