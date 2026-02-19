import Foundation
import SwiftCSV

enum CSVParser {
    static func parse(url: URL) throws -> [String: PatientAddress] {
        let csv = try CSV<Named>(url: url, delimiter: .semicolon)

        var patients: [String: PatientAddress] = [:]

        for row in csv.rows {
            let first = (row["first name"] ?? "").trimmingCharacters(in: .whitespaces)
            let last = (row["last name"] ?? "").trimmingCharacters(in: .whitespaces)
            guard !first.isEmpty, !last.isEmpty else { continue }

            let fullName = "\(first) \(last)"

            let street = (row["address street"] ?? "").trimmingCharacters(in: .whitespaces)
            let number = (row["address number"] ?? "").trimmingCharacters(in: .whitespaces)
            var postal = (row["address postal code"] ?? "").trimmingCharacters(in: .whitespaces)
            let neighborhood = (row["address neighbordhood"] ?? "").trimmingCharacters(in: .whitespaces)
            let city = (row["address city"] ?? "").trimmingCharacters(in: .whitespaces)

            if !isPostalCode(postal), isPostalCode(neighborhood) {
                postal = neighborhood
            }

            patients[fullName] = PatientAddress(
                street: street,
                number: number,
                postalCode: postal,
                city: city
            )
        }

        return patients
    }

    private static func isPostalCode(_ value: String) -> Bool {
        value.range(of: #"^\d{2}-\d{3}$"#, options: .regularExpression) != nil
    }
}
