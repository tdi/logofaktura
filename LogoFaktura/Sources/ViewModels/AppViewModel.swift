import Foundation
import SwiftUI

enum AppStep {
    case upload
    case selectPatients
    case kontrahenci
    case preview
}

struct PatientGroup: Identifiable {
    let id = UUID()
    let name: String
    let visits: [Visit]
    var selected: Bool = true

    var totalAmount: Double {
        visits.reduce(0) { $0 + $1.amount }
    }
}

struct RachunekRow: Identifiable {
    let id = UUID()
    let patient: String
    let dataWystawienia: String
    let dataSprzedazy: String
    let service: String
    let amount: Double
    let visitCount: Int
    let firstAppearanceIndex: Int
    var ulica: String
    var kodPocztowy: String
    var miejscowosc: String
    var rachunek: Rachunek
    var selected: Bool = true
    var status: SendStatus = .ready
}

enum SendStatus: Equatable {
    case ready
    case sending
    case success
    case error(String)

    var label: String {
        switch self {
        case .ready: "Gotowy"
        case .sending: "Wysyłanie..."
        case .success: "Wysłano"
        case .error(let msg): "Błąd: \(msg)"
        }
    }
}

struct KontrahentRow: Identifiable {
    let id = UUID()
    let patient: String
    var ulica: String
    var kodPocztowy: String
    var miejscowosc: String
    var ifirmaId: String?
    var selected: Bool = true
    var saveStatus: SaveStatus = .idle

    var hasCompleteAddress: Bool {
        !kodPocztowy.isEmpty && !miejscowosc.isEmpty
    }
}

enum SaveStatus: Equatable {
    case idle
    case saving
    case saved
    case error(String)

    var label: String {
        switch self {
        case .idle: "---"
        case .saving: "Zapisywanie..."
        case .saved: "Zapisano"
        case .error(let msg): "Błąd: \(msg)"
        }
    }
}

final class AppViewModel: ObservableObject {
    @Published var step: AppStep = .upload
    @Published var visits: [Visit] = []
    @Published var patientsDB: [String: PatientAddress] = [:]
    @Published var patientGroups: [PatientGroup] = []
    @Published var kontrahentRows: [KontrahentRow] = []
    @Published var rachunkiRows: [RachunekRow] = []
    @Published var errorMessage: String?
    @Published var showError = false
    @Published var isSending = false
    @Published var isFetchingAddresses = false
    @Published var isSavingKontrahenci = false
    @Published var sentCount = 0
    @Published var totalCount = 0

    @Published var excelFileName: String?
    @Published var csvFileName: String?

    var visitMonth: String? {
        guard let firstDate = visits.first?.date else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: firstDate).capitalized
    }

    // MARK: - File Import

    func importExcel(url: URL) {
        do {
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }

            visits = try ExcelParser.parse(url: url)
            excelFileName = url.lastPathComponent

            let grouped = Dictionary(grouping: visits, by: { $0.patient })
            patientGroups = grouped.map { name, visits in
                PatientGroup(name: name, visits: visits)
            }.sorted { $0.name < $1.name }
        } catch {
            showError(error.localizedDescription)
        }
    }

    func proceedToPatients() {
        step = .selectPatients
    }

    func importCSV(url: URL) {
        do {
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }

            patientsDB = try CSVParser.parse(url: url)
            csvFileName = url.lastPathComponent
        } catch {
            showError(error.localizedDescription)
        }
    }

    // MARK: - Patient Selection

    func togglePatient(_ group: PatientGroup) {
        guard let index = patientGroups.firstIndex(where: { $0.id == group.id }) else { return }
        patientGroups[index].selected.toggle()
    }

    func selectAll() {
        for i in patientGroups.indices {
            patientGroups[i].selected = true
        }
    }

    func deselectAll() {
        for i in patientGroups.indices {
            patientGroups[i].selected = false
        }
    }

    var selectedPatientCount: Int {
        patientGroups.filter(\.selected).count
    }

    var selectedVisitCount: Int {
        patientGroups.filter(\.selected).reduce(0) { $0 + $1.visits.count }
    }

    // MARK: - Build Kontrahenci

    func buildKontrahenci() {
        kontrahentRows = patientGroups
            .filter(\.selected)
            .map { group -> KontrahentRow in
                let addr = findAddress(name: group.name, db: patientsDB)
                return KontrahentRow(
                    patient: group.name,
                    ulica: addr.fullStreet,
                    kodPocztowy: addr.postalCode,
                    miejscowosc: addr.city
                )
            }
            .sorted { $0.patient < $1.patient }

        step = .kontrahenci
    }

    private func findAddress(name: String, db: [String: PatientAddress]) -> PatientAddress {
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

    private func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
         .components(separatedBy: .whitespaces)
         .filter { !$0.isEmpty }
         .joined(separator: " ")
    }

    // MARK: - Kontrahent Address Editing

    func updateKontrahentAddress(id: UUID, ulica: String, kodPocztowy: String, miejscowosc: String) {
        guard let i = kontrahentRows.firstIndex(where: { $0.id == id }) else { return }
        kontrahentRows[i].ulica = ulica
        kontrahentRows[i].kodPocztowy = kodPocztowy
        kontrahentRows[i].miejscowosc = miejscowosc
    }

    func toggleKontrahent(_ row: KontrahentRow) {
        guard let i = kontrahentRows.firstIndex(where: { $0.id == row.id }) else { return }
        kontrahentRows[i].selected.toggle()
    }

    func selectAllKontrahenci() {
        for i in kontrahentRows.indices {
            kontrahentRows[i].selected = true
        }
    }

    func deselectAllKontrahenci() {
        for i in kontrahentRows.indices {
            kontrahentRows[i].selected = false
        }
    }

    var selectedKontrahentCount: Int {
        kontrahentRows.filter(\.selected).count
    }

    // MARK: - Fetch Kontrahent Addresses from ifirma

    func fetchKontrahentAddressesFromIfirma(username: String, fakturaKey: String) async {
        isFetchingAddresses = true
        defer { isFetchingAddresses = false }

        for i in kontrahentRows.indices {
            let row = kontrahentRows[i]

            do {
                if let result = try await IfirmaAPIClient.fetchKontrahent(
                    name: row.patient,
                    username: username,
                    fakturaKey: fakturaKey
                ) {
                    if !result.identyfikator.isEmpty {
                        kontrahentRows[i].ifirmaId = result.identyfikator
                    }
                    kontrahentRows[i].ulica = usableValue(result.ulica, fallback: row.ulica)
                    kontrahentRows[i].kodPocztowy = usableValue(result.kodPocztowy, fallback: row.kodPocztowy)
                    kontrahentRows[i].miejscowosc = usableValue(result.miejscowosc, fallback: row.miejscowosc)
                }
            } catch {
                // Skip — leave address for manual editing
            }
        }
    }

    // MARK: - Save Kontrahenci to ifirma

    func saveKontrahenciToIfirma(username: String, fakturaKey: String) async {
        isSavingKontrahenci = true
        defer { isSavingKontrahenci = false }

        for i in kontrahentRows.indices {
            let row = kontrahentRows[i]
            guard row.selected else { continue }
            guard row.hasCompleteAddress else { continue }
            if row.saveStatus == .saved { continue }

            kontrahentRows[i].saveStatus = .saving

            do {
                // If we don't have an ifirmaId yet, search first to avoid creating duplicates
                var identyfikator = row.ifirmaId
                if identyfikator == nil {
                    if let existing = try await IfirmaAPIClient.fetchKontrahent(
                        name: row.patient,
                        username: username,
                        fakturaKey: fakturaKey
                    ), !existing.identyfikator.isEmpty {
                        identyfikator = existing.identyfikator
                        kontrahentRows[i].ifirmaId = identyfikator
                    }
                }

                let response = try await IfirmaAPIClient.upsertKontrahent(
                    identyfikator: identyfikator,
                    nazwa: row.patient,
                    ulica: row.ulica,
                    kodPocztowy: row.kodPocztowy,
                    miejscowosc: row.miejscowosc,
                    username: username,
                    fakturaKey: fakturaKey
                )

                if response.kod == 0 {
                    kontrahentRows[i].saveStatus = .saved
                    // For newly created kontrahenci, parse the returned identyfikator
                    if row.ifirmaId == nil,
                       let data = response.raw.data(using: .utf8),
                       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let resp = json["response"] as? [String: Any],
                       let id = resp["Identyfikator"] as? String {
                        kontrahentRows[i].ifirmaId = id
                    }
                } else {
                    kontrahentRows[i].saveStatus = .error(response.message)
                }
            } catch {
                kontrahentRows[i].saveStatus = .error(error.localizedDescription)
            }
        }
    }

    // MARK: - Build Rachunki

    func buildRachunki() {
        // Build a lookup from kontrahentRows for finalized addresses
        var kontrahentAddresses: [String: KontrahentRow] = [:]
        for row in kontrahentRows {
            kontrahentAddresses[row.patient] = row
        }

        let sortedVisits = visits.sorted { $0.date < $1.date }

        var firstAppearance: [String: Int] = [:]
        for (index, visit) in sortedVisits.enumerated() {
            if firstAppearance[visit.patient] == nil {
                firstAppearance[visit.patient] = index
            }
        }

        rachunkiRows = patientGroups
            .filter(\.selected)
            .map { group -> RachunekRow in
                let rachunek = RachunekBuilder.build(
                    patient: group.name,
                    visits: group.visits,
                    patientsDB: patientsDB
                )
                // Override addresses with finalized kontrahent data
                let kontrahent = kontrahentAddresses[group.name]
                let ulica = kontrahent?.ulica ?? rachunek.kontrahent.ulica
                let kodPocztowy = kontrahent?.kodPocztowy ?? rachunek.kontrahent.kodPocztowy
                let miejscowosc = kontrahent?.miejscowosc ?? rachunek.kontrahent.miejscowosc

                var finalRachunek = rachunek
                finalRachunek.kontrahent.ulica = ulica
                finalRachunek.kontrahent.kodPocztowy = kodPocztowy
                finalRachunek.kontrahent.miejscowosc = miejscowosc

                let pozycjeDesc = rachunek.pozycje
                    .map { $0.nazwaPelna }
                    .joined(separator: ", ")
                return RachunekRow(
                    patient: group.name,
                    dataWystawienia: rachunek.dataWystawienia,
                    dataSprzedazy: rachunek.dataSprzedazy,
                    service: pozycjeDesc,
                    amount: rachunek.zaplacono,
                    visitCount: rachunek.pozycje.count,
                    firstAppearanceIndex: firstAppearance[group.name] ?? Int.max,
                    ulica: ulica,
                    kodPocztowy: kodPocztowy,
                    miejscowosc: miejscowosc,
                    rachunek: finalRachunek
                )
            }
            .sorted { $0.firstAppearanceIndex < $1.firstAppearanceIndex }

        totalCount = rachunkiRows.count
        sentCount = 0
        step = .preview
    }

    // MARK: - Address Editing (Rachunki)

    func updateAddress(id: UUID, ulica: String, kodPocztowy: String, miejscowosc: String) {
        guard let i = rachunkiRows.firstIndex(where: { $0.id == id }) else { return }
        rachunkiRows[i].ulica = ulica
        rachunkiRows[i].kodPocztowy = kodPocztowy
        rachunkiRows[i].miejscowosc = miejscowosc
        rachunkiRows[i].rachunek.kontrahent.ulica = ulica
        rachunkiRows[i].rachunek.kontrahent.kodPocztowy = kodPocztowy
        rachunkiRows[i].rachunek.kontrahent.miejscowosc = miejscowosc
    }

    private func usableValue(_ value: String, fallback: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty || trimmed == "-" || trimmed == "." || trimmed == "--" {
            return fallback
        }
        return trimmed
    }

    // MARK: - Send

    func sendAll(username: String, rachunekKey: String) async {
        isSending = true
        sentCount = rachunkiRows.filter { $0.status == .success }.count

        for i in rachunkiRows.indices {
            guard rachunkiRows[i].selected else { continue }
            if rachunkiRows[i].status == .success { continue }

            rachunkiRows[i].status = .sending

            do {
                let response = try await IfirmaAPIClient.sendRachunek(
                    payload: rachunkiRows[i].rachunek,
                    username: username,
                    rachunekKey: rachunekKey
                )

                if response.kod == 0 {
                    rachunkiRows[i].status = .success
                    sentCount += 1
                } else {
                    rachunkiRows[i].status = .error(response.message)
                }
            } catch {
                rachunkiRows[i].status = .error(error.localizedDescription)
            }
        }

        isSending = false
    }

    var allSent: Bool {
        rachunkiRows.filter(\.selected).allSatisfy { $0.status == .success }
    }

    // MARK: - Rachunki Selection

    func toggleRachunek(_ row: RachunekRow) {
        guard let i = rachunkiRows.firstIndex(where: { $0.id == row.id }) else { return }
        rachunkiRows[i].selected.toggle()
    }

    func selectAllRachunki() {
        for i in rachunkiRows.indices {
            rachunkiRows[i].selected = true
        }
    }

    func deselectAllRachunki() {
        for i in rachunkiRows.indices {
            rachunkiRows[i].selected = false
        }
    }

    var selectedRachunkiCount: Int {
        rachunkiRows.filter(\.selected).count
    }

    // MARK: - Navigation

    func goBack() {
        switch step {
        case .upload: break
        case .selectPatients: step = .upload
        case .kontrahenci: step = .selectPatients
        case .preview: step = .kontrahenci
        }
    }

    func reset() {
        step = .upload
        visits = []
        patientsDB = [:]
        patientGroups = []
        kontrahentRows = []
        rachunkiRows = []
        excelFileName = nil
        csvFileName = nil
        sentCount = 0
        totalCount = 0
    }

    // MARK: - Errors

    private func showError(_ message: String) {
        errorMessage = message
        showError = true
    }
}
