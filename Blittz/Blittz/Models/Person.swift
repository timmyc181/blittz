import SwiftData

@Model
final class Person {
    var name: String
    var year: String
    var imageName: String
    var role: String = ""
    var hometown: String = ""
    var major: String = ""
    var extracurriculars: String = ""
    var interests: String = ""
    var personalityTraits: [String] = []
    var desiredTraits: [String] = []
    var photoURL: String = ""
    var intakeTimestamp: String = ""
    var intakeSourceID: String = ""
    var intakeIdentity: String = ""

    init(name: String, year: String, imageName: String) {
        self.name = name
        self.year = year
        self.imageName = imageName
    }
}
