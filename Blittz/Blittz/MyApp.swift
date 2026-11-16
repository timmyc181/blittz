import SwiftUI
import SwiftData
import OSLog

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Week.self, Match.self, Person.self]) { result in
            do {
                let container = try result.get()
                let context = container.mainContext
                if try context.fetchCount(FetchDescriptor<Week>()) == 0 {
                    context.insert(Week(weekNumber: 1))
                }

                if try context.fetchCount(FetchDescriptor<Person>()) == 0 {
                    let people = [
                        Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile1"),
                        Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
                        Person(name: "Olivia Morgan", year: "Junior", imageName: "SampleProfile3"),
                        Person(name: "Ava Fields", year: "Junior", imageName: "SampleProfile4"),
                        Person(name: "Amelia Reed", year: "Sophomore", imageName: "SampleProfile5"),
                        Person(name: "Lily Bloom", year: "Sophomore", imageName: "SampleProfile6"),
                        Person(name: "Emma Brooks", year: "Junior", imageName: "SampleProfile1"),
                        Person(name: "Sofia Hayes", year: "Freshman", imageName: "SampleProfile2"),
                        Person(name: "Grace Parker", year: "Sophomore", imageName: "SampleProfile3"),
                        Person(name: "Mia Collins", year: "Freshman", imageName: "SampleProfile4"),
                        Person(name: "Ella Bennett", year: "Junior", imageName: "SampleProfile5"),
                        Person(name: "Zoe Mitchell", year: "Sophomore", imageName: "SampleProfile6")
                    ]
                    for person in people {
                        context.insert(person)
                    }
                }

                if context.hasChanges {
                    try context.save()
                }
            } catch {
                Logger(subsystem: "Blittz", category: "Persistence")
                    .error("Failed to initialize database: \(error.localizedDescription)")
            }
        }
    }
}
