import SwiftUI

struct RachunkiTableView: View {
    @ObservedObject var viewModel: AppViewModel
    @AppStorage("ifirmaUsername") private var username = ""
    @AppStorage("ifirmaRachunekKey") private var rachunekKey = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Podgląd rachunków")
                        .font(.title2)
                        .fontWeight(.semibold)

                    if let month = viewModel.visitMonth {
                        Text(month)
                            .font(.title3)
                            .foregroundStyle(.tint)
                    }
                }

                Spacer()

                Text("\(viewModel.selectedRachunkiCount)/\(viewModel.rachunkiRows.count) zaznaczonych")
                    .foregroundStyle(.secondary)

                Button("Zaznacz wszystkie") {
                    viewModel.selectAllRachunki()
                }
                .disabled(viewModel.isSending)

                Button("Odznacz wszystkie") {
                    viewModel.deselectAllRachunki()
                }
                .disabled(viewModel.isSending)
            }

            Table(viewModel.rachunkiRows) {
                TableColumn("") { row in
                    Toggle("", isOn: Binding(
                        get: {
                            viewModel.rachunkiRows.first(where: { $0.id == row.id })?.selected ?? row.selected
                        },
                        set: { _ in
                            viewModel.toggleRachunek(row)
                        }
                    ))
                    .toggleStyle(.checkbox)
                    .disabled(viewModel.isSending || row.status == .success)
                }
                .width(min: 30, ideal: 30)

                TableColumn("#") { row in
                    if let idx = viewModel.rachunkiRows.firstIndex(where: { $0.id == row.id }) {
                        Text("\(idx + 1)")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .width(min: 30, ideal: 35)

                TableColumn("Pacjent") { row in
                    Text(row.patient)
                }
                .width(min: 140, ideal: 180)

                TableColumn("Wizyty") { row in
                    Text("\(row.visitCount)")
                        .monospacedDigit()
                }
                .width(min: 50, ideal: 55)

                TableColumn("Kwota") { row in
                    Text(String(format: "%.2f PLN", row.amount))
                        .monospacedDigit()
                }
                .width(min: 80, ideal: 100)

                TableColumn("Ulica") { row in
                    TextField("", text: addressBinding(for: row, keyPath: \.ulica, update: { newValue in
                        viewModel.updateAddress(
                            id: row.id,
                            ulica: newValue,
                            kodPocztowy: row.kodPocztowy,
                            miejscowosc: row.miejscowosc
                        )
                    }))
                    .lineLimit(1)
                    .foregroundStyle(isPlaceholderAddress(row) ? .orange : .primary)
                    .disabled(row.status == .success || row.status == .sending)
                }
                .width(min: 100, ideal: 140)

                TableColumn("Kod") { row in
                    TextField("", text: addressBinding(for: row, keyPath: \.kodPocztowy, update: { newValue in
                        viewModel.updateAddress(
                            id: row.id,
                            ulica: row.ulica,
                            kodPocztowy: newValue,
                            miejscowosc: row.miejscowosc
                        )
                    }))
                    .foregroundStyle(isPlaceholderAddress(row) ? .orange : .primary)
                    .disabled(row.status == .success || row.status == .sending)
                }
                .width(min: 60, ideal: 70)

                TableColumn("Miejscowość") { row in
                    TextField("", text: addressBinding(for: row, keyPath: \.miejscowosc, update: { newValue in
                        viewModel.updateAddress(
                            id: row.id,
                            ulica: row.ulica,
                            kodPocztowy: row.kodPocztowy,
                            miejscowosc: newValue
                        )
                    }))
                    .foregroundStyle(isPlaceholderAddress(row) ? .orange : .primary)
                    .disabled(row.status == .success || row.status == .sending)
                }
                .width(min: 80, ideal: 110)

                TableColumn("Data sprzedaży") { row in
                    Text(row.dataSprzedazy)
                }
                .width(min: 90, ideal: 100)

                TableColumn("Status") { row in
                    statusView(row.status)
                }
                .width(min: 120, ideal: 180)
            }

            HStack {
                Button("Wstecz") {
                    viewModel.goBack()
                }
                .disabled(viewModel.isSending)

                Spacer()

                summaryBar

                Spacer()

                Button("Wyślij zaznaczone (\(viewModel.selectedRachunkiCount))") {
                    Task {
                        await viewModel.sendAll(
                            username: username,
                            rachunekKey: rachunekKey
                        )
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    viewModel.isSending
                    || !settingsConfigured
                    || viewModel.allSent
                    || viewModel.selectedRachunkiCount == 0
                )
            }

            if !settingsConfigured {
                Text("Skonfiguruj dane logowania w Ustawieniach (Cmd+,)")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
    }

    private var settingsConfigured: Bool {
        !username.isEmpty && !rachunekKey.isEmpty
    }

    @ViewBuilder
    private var summaryBar: some View {
        if viewModel.isSending || viewModel.sentCount > 0 {
            HStack(spacing: 6) {
                if viewModel.isSending {
                    ProgressView()
                        .controlSize(.small)
                }

                let errorCount = viewModel.rachunkiRows.filter {
                    if case .error = $0.status { return true }
                    return false
                }.count

                Text("Wysłano \(viewModel.sentCount)/\(viewModel.totalCount) rachunków")
                    .fontWeight(.medium)

                if errorCount > 0 {
                    Text("(\(errorCount) błędów")
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private func isPlaceholderAddress(_ row: RachunekRow) -> Bool {
        row.ulica.isEmpty || row.kodPocztowy.isEmpty || row.miejscowosc.isEmpty
    }

    private func addressBinding(
        for row: RachunekRow,
        keyPath: KeyPath<RachunekRow, String>,
        update: @escaping (String) -> Void
    ) -> Binding<String> {
        Binding(
            get: {
                guard let current = viewModel.rachunkiRows.first(where: { $0.id == row.id }) else {
                    return row[keyPath: keyPath]
                }
                return current[keyPath: keyPath]
            },
            set: { newValue in
                update(newValue)
            }
        )
    }

    @ViewBuilder
    private func statusView(_ status: SendStatus) -> some View {
        switch status {
        case .ready:
            Label("Gotowy", systemImage: "circle")
                .foregroundStyle(.secondary)
        case .sending:
            HStack(spacing: 4) {
                ProgressView()
                    .controlSize(.small)
                Text("Wysyłanie...")
            }
        case .success:
            Label("Wysłano", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .error(let msg):
            Label(msg, systemImage: "xmark.circle.fill")
                .foregroundStyle(.red)
                .lineLimit(2)
                .help(msg)
        }
    }
}
