import CryptoKit
import Foundation

enum IfirmaAPIClient {
    static let apiURL = "https://www.ifirma.pl/iapi/rachunekkraj.json"
    static let accountingURL = "https://www.ifirma.pl/iapi/abonent/miesiacksiegowy.json"
    static let kontrahenciURL = "https://www.ifirma.pl/iapi/kontrahenci"

    struct APIResponse {
        let statusCode: Int
        let kod: Int
        let message: String
        let raw: String
    }

    struct KontrahentResult {
        let identyfikator: String
        let nazwa: String
        let ulica: String
        let kodPocztowy: String
        let miejscowosc: String
    }

    static func fetchKontrahent(
        name: String,
        username: String,
        fakturaKey: String
    ) async throws -> KontrahentResult? {
        guard let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return nil
        }
        let url = "\(kontrahenciURL)/\(encoded).json"

        let digest = computeHMAC(
            apiKeyHex: fakturaKey,
            url: url,
            username: username,
            keyName: "faktura",
            jsonBody: ""
        )

        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("IAPIS user=\(username), hmac-sha1=\(digest)", forHTTPHeaderField: "Authentication")

        let (data, _) = try await URLSession.shared.data(for: request)

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let response = json["response"] as? [String: Any],
              let kod = response["Kod"] as? Int,
              kod == 0,
              let wynik = response["Wynik"] as? [[String: Any]]
        else {
            return nil
        }

        // Prefer a result that has address data; fall back to first result (for identyfikator)
        var firstResult: KontrahentResult?
        for item in wynik {
            let identyfikator = item["Identyfikator"] as? String ?? ""
            let ulica = item["Ulica"] as? String ?? ""
            let kodPocztowy = item["KodPocztowy"] as? String ?? ""
            let miejscowosc = item["Miejscowosc"] as? String ?? ""

            let result = KontrahentResult(
                identyfikator: identyfikator,
                nazwa: item["Nazwa"] as? String ?? "",
                ulica: ulica,
                kodPocztowy: kodPocztowy,
                miejscowosc: miejscowosc
            )

            if !ulica.isEmpty || !kodPocztowy.isEmpty || !miejscowosc.isEmpty {
                return result
            }
            if firstResult == nil {
                firstResult = result
            }
        }

        return firstResult
    }

    static func sendRachunek(
        payload: Rachunek,
        username: String,
        rachunekKey: String
    ) async throws -> APIResponse {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        let jsonData = try encoder.encode(payload)
        let jsonBody = String(data: jsonData, encoding: .utf8) ?? ""

        let digest = computeHMAC(
            apiKeyHex: rachunekKey,
            url: apiURL,
            username: username,
            keyName: "rachunek",
            jsonBody: jsonBody
        )

        var request = URLRequest(url: URL(string: apiURL)!)
        request.httpMethod = "POST"
        request.httpBody = jsonBody.data(using: .utf8)
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("IAPIS user=\(username), hmac-sha1=\(digest)", forHTTPHeaderField: "Authentication")

        let (data, response) = try await URLSession.shared.data(for: request)
        let httpResponse = response as! HTTPURLResponse
        let rawBody = String(data: data, encoding: .utf8) ?? ""

        var kod = -1
        var message = rawBody
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let resp = json["response"] as? [String: Any] {
            kod = resp["Kod"] as? Int ?? -1
            message = resp["Informacja"] as? String ?? rawBody
        }

        return APIResponse(
            statusCode: httpResponse.statusCode,
            kod: kod,
            message: message,
            raw: rawBody
        )
    }

    static func testConnection(
        username: String,
        abonentKey: String
    ) async throws -> String {
        let url = accountingURL
        let digest = computeHMAC(
            apiKeyHex: abonentKey,
            url: url,
            username: username,
            keyName: "abonent",
            jsonBody: ""
        )

        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("IAPIS user=\(username), hmac-sha1=\(digest)", forHTTPHeaderField: "Authentication")

        let (data, response) = try await URLSession.shared.data(for: request)
        let httpResponse = response as! HTTPURLResponse
        if httpResponse.statusCode == 200 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let resp = json["response"] as? [String: Any],
               let rok = resp["RokKsiegowy"],
               let miesiac = resp["MiesiacKsiegowy"] {
                return "Połączenie OK — miesiąc księgowy: \(miesiac)/\(rok)"
            }
            return "Połączenie OK"
        } else {
            return "Błąd (\(httpResponse.statusCode))"
        }
    }

    static func upsertKontrahent(
        identyfikator: String?,
        nazwa: String,
        ulica: String,
        kodPocztowy: String,
        miejscowosc: String,
        username: String,
        fakturaKey: String
    ) async throws -> APIResponse {
        let isUpdate = identyfikator != nil
        let url: String
        if let id = identyfikator,
           let encoded = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) {
            url = "\(kontrahenciURL)/\(encoded).json"
        } else {
            url = "\(kontrahenciURL).json"
        }

        let body: [String: Any] = [
            "Nazwa": nazwa,
            "Ulica": ulica,
            "KodPocztowy": kodPocztowy,
            "Miejscowosc": miejscowosc,
            "OsobaFizyczna": true,
        ]
        let jsonData = try JSONSerialization.data(withJSONObject: body)
        let jsonBody = String(data: jsonData, encoding: .utf8) ?? ""

        let digest = computeHMAC(
            apiKeyHex: fakturaKey,
            url: url,
            username: username,
            keyName: "faktura",
            jsonBody: jsonBody
        )

        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = isUpdate ? "PUT" : "POST"
        request.httpBody = jsonBody.data(using: .utf8)
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("IAPIS user=\(username), hmac-sha1=\(digest)", forHTTPHeaderField: "Authentication")

        let (data, response) = try await URLSession.shared.data(for: request)
        let httpResponse = response as! HTTPURLResponse
        let rawBody = String(data: data, encoding: .utf8) ?? ""

        var kod = -1
        var message = rawBody
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let resp = json["response"] as? [String: Any] {
            kod = resp["Kod"] as? Int ?? -1
            message = resp["Informacja"] as? String ?? rawBody
        }

        return APIResponse(
            statusCode: httpResponse.statusCode,
            kod: kod,
            message: message,
            raw: rawBody
        )
    }

    private static func computeHMAC(
        apiKeyHex: String,
        url: String,
        username: String,
        keyName: String,
        jsonBody: String
    ) -> String {
        let keyBytes = hexToBytes(apiKeyHex)
        let key = SymmetricKey(data: keyBytes)
        let message = "\(url)\(username)\(keyName)\(jsonBody)"
        let messageData = Data(message.utf8)
        let mac = HMAC<Insecure.SHA1>.authenticationCode(for: messageData, using: key)
        return mac.map { String(format: "%02x", $0) }.joined()
    }

    private static func hexToBytes(_ hex: String) -> Data {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        var data = Data()
        var index = cleaned.startIndex
        while index < cleaned.endIndex {
            guard let nextIndex = cleaned.index(index, offsetBy: 2, limitedBy: cleaned.endIndex) else {
                break
            }
            let byteString = cleaned[index..<nextIndex]
            if let byte = UInt8(byteString, radix: 16) {
                data.append(byte)
            }
            index = nextIndex
        }
        return data
    }
}
