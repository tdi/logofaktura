import Foundation

struct Visit: Identifiable {
    let id = UUID()
    let date: Date
    let patient: String
    let service: String
    let amount: Double
}
