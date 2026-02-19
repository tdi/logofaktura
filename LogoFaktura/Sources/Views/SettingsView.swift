import SwiftUI

struct SettingsView: View {
    @AppStorage("ifirmaUsername") private var username = ""
    @AppStorage("ifirmaRachunekKey") private var rachunekKey = ""
    @AppStorage("ifirmaFakturaKey") private var fakturaKey = ""
    @AppStorage("ifirmaAbonentKey") private var abonentKey = ""

    @State private var testResult: String?
    @State private var isTesting = false

    var body: some View {
        Form {
            Section("Dane logowania ifirma.pl") {
                TextField("Nazwa użytkownika (login)", text: $username)
                    .textFieldStyle(.roundedBorder)

                SecureField("Klucz API rachunek", text: $rachunekKey)
                    .textFieldStyle(.roundedBorder)

                SecureField("Klucz API faktura", text: $fakturaKey)
                    .textFieldStyle(.roundedBorder)

                SecureField("Klucz API abonent", text: $abonentKey)
                    .textFieldStyle(.roundedBorder)
            }

            Section {
                HStack {
                    Button("Test połączenia") {
                        testConnection()
                    }
                    .disabled(username.isEmpty || abonentKey.isEmpty || isTesting)

                    if isTesting {
                        ProgressView()
                            .controlSize(.small)
                    }

                    if let result = testResult {
                        Text(result)
                            .foregroundStyle(result.hasPrefix("Połączenie OK") ? .green : .red)
                            .font(.caption)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 450, height: 300)
    }

    private func testConnection() {
        isTesting = true
        testResult = nil

        Task {
            do {
                let result = try await IfirmaAPIClient.testConnection(
                    username: username,
                    abonentKey: abonentKey
                )
                testResult = result
            } catch {
                testResult = "Błąd: \(error.localizedDescription)"
            }
            isTesting = false
        }
    }
}
