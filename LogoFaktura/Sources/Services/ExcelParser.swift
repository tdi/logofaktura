import CoreXLSX
import Foundation

enum ExcelParser {
    enum ParseError: LocalizedError {
        case fileNotFound
        case emptyFile
        case noHeaderRow
        case missingColumns([String])

        var errorDescription: String? {
            switch self {
            case .fileNotFound: "Nie znaleziono pliku Excel"
            case .emptyFile: "Plik Excel jest pusty"
            case .noHeaderRow: "Brak wiersza nagłówkowego"
            case .missingColumns(let cols): "Brakujące kolumny: \(cols.joined(separator: ", "))"
            }
        }
    }

    static func parse(url: URL) throws -> [Visit] {
        guard let file = XLSXFile(filepath: url.path) else {
            throw ParseError.fileNotFound
        }

        let sharedStrings = try file.parseSharedStrings()

        var worksheet: Worksheet?
        for wbk in try file.parseWorkbooks() {
            for (_, path) in try file.parseWorksheetPathsAndNames(workbook: wbk) {
                worksheet = try file.parseWorksheet(at: path)
                break
            }
            if worksheet != nil { break }
        }

        guard let ws = worksheet, let data = ws.data else {
            throw ParseError.emptyFile
        }

        let rows = data.rows
        guard let headerRow = rows.first else {
            throw ParseError.noHeaderRow
        }

        var headerByColumn: [String: String] = [:]
        for cell in headerRow.cells {
            let colKey = cell.reference.column.value
            let text: String
            if let ss = sharedStrings, let sv = cell.stringValue(ss) {
                text = sv
            } else if let v = cell.value {
                text = v
            } else {
                continue
            }
            headerByColumn[colKey] = text.trimmingCharacters(in: .whitespaces)
        }

        let requiredColumns = ["Data", "Pacjent", "Wartość"]
        let missingColumns = requiredColumns.filter { col in
            !headerByColumn.values.contains(col)
        }
        if !missingColumns.isEmpty {
            throw ParseError.missingColumns(missingColumns)
        }

        let colForHeader: (String) -> String? = { name in
            headerByColumn.first(where: { $0.value == name })?.key
        }

        let dateCol = colForHeader("Data")
        let patientCol = colForHeader("Pacjent")
        let serviceCol = colForHeader("Usługi")
        let amountCol = colForHeader("Wartość")

        var visits: [Visit] = []

        for row in rows.dropFirst() {
            let cellValue: (String?) -> String? = { col in
                guard let col else { return nil }
                guard let cell = row.cells.first(where: { $0.reference.column.value == col }) else {
                    return nil
                }
                if let ss = sharedStrings, let sv = cell.stringValue(ss) {
                    return sv.trimmingCharacters(in: .whitespaces)
                }
                return cell.value?.trimmingCharacters(in: .whitespaces)
            }

            let rawDate = cellValue(dateCol) ?? ""
            let patient = cellValue(patientCol) ?? ""
            let service = cellValue(serviceCol) ?? ""
            let rawAmount = cellValue(amountCol) ?? "0"

            guard !patient.isEmpty, let visitDate = parseDate(rawDate) else { continue }

            let amount = parseAmount(rawAmount)

            visits.append(Visit(
                date: visitDate,
                patient: patient,
                service: service,
                amount: amount
            ))
        }

        return visits
    }

    private static func parseDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return nil }

        let formats = ["d.MM.yyyy", "dd.MM.yyyy", "yyyy-MM-dd"]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")

        for fmt in formats {
            formatter.dateFormat = fmt
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }
        return nil
    }

    private static func parseAmount(_ raw: String) -> Double {
        let cleaned = raw
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespaces)
        return Double(cleaned) ?? 0.0
    }
}
