import Foundation

struct PatientAddress {
    let street: String
    let number: String
    let postalCode: String
    let city: String

    var fullStreet: String {
        let combined = number.isEmpty ? street : "\(street) \(number)"
        return combined.trimmingCharacters(in: .whitespaces)
    }
}
