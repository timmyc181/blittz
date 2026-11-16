import SwiftData

@Model
final class Person {
    var name: String
    var year: String
    var imageName: String

    init(name: String, year: String, imageName: String) {
        self.name = name
        self.year = year
        self.imageName = imageName
    }
}
