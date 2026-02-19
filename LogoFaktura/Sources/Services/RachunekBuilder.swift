import Foundation

enum RachunekBuilder {
    static func build(patient: String, visits: [Visit], patientsDB: [String: PatientAddress]) -> Rachunek {
        let addr = findAddress(name: patient, db: patientsDB)
        let sorted = visits.sorted { $0.date < $1.date }
        let lastVisitDate = sorted.last!.date
        let eom = lastDayOfMonth(lastVisitDate)
        let totalAmount = visits.reduce(0.0) { $0 + $1.amount }

        let pozycje = sorted.map { visit in
            let dateStr = formatDate(visit.date, format: "dd.MM.yyyy")
            return Rachunek.Pozycja(
                nazwaPelna: "Konsultacja neurologopedyczna (\(dateStr))",
                cenaJednostkowa: visit.amount
            )
        }

        return Rachunek(
            dataWystawienia: formatDate(eom, format: "yyyy-MM-dd"),
            dataSprzedazy: formatDate(lastVisitDate, format: "yyyy-MM-dd"),
            zaplacono: totalAmount,
            kontrahent: Rachunek.Kontrahent(
                nazwa: patient,
                ulica: addr.fullStreet,
                kodPocztowy: addr.postalCode,
                miejscowosc: addr.city
            ),
            pozycje: pozycje
        )
    }

    private static func findAddress(name: String, db: [String: PatientAddress]) -> PatientAddress {
        if let addr = db[name], !addr.street.isEmpty {
            return addr
        }
        let normalizedName = normalize(name)
        for (key, addr) in db where normalize(key) == normalizedName {
            if !addr.street.isEmpty {
                return addr
            }
        }
        return PatientAddress(street: "", number: "", postalCode: "", city: "")
    }

    private static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
         .components(separatedBy: .whitespaces)
         .filter { !$0.isEmpty }
         .joined(separator: " ")
    }

    private static func lastDayOfMonth(_ date: Date) -> Date {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month], from: date)
        guard let firstOfMonth = cal.date(from: comps),
              let nextMonth = cal.date(byAdding: .month, value: 1, to: firstOfMonth),
              let lastDay = cal.date(byAdding: .day, value: -1, to: nextMonth) else {
            return date
        }
        return lastDay
    }

    private static func formatDate(_ date: Date, format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "pl_PL")
        return formatter.string(from: date)
    }
}
