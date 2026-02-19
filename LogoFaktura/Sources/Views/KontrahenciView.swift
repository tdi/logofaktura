import SwiftUI

struct KontrahenciView: View {
    @ObservedObject var viewModel: AppViewModel
    @AppStorage("ifirmaUsername") private var username = ""
    @AppStorage("ifirmaFakturaKey") private var fakturaKey = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Kontrahenci")
                        .font(.title2)
                        .fontWeight(.semibold)

                    if let month = viewModel.visitMonth {
                        Text(month)
                            .font(.title3)
                            .foregroundStyle(.tint)
                    }
                }

                Spacer()

                Text("\(viewModel.selectedKontrahentCount)/\(viewModel.kontrahentRows.count) zaznaczonych")
                    .foregroundStyle(.secondary)

                Button("Zaznacz wszystkich") {
                    viewModel.selectAllKontrahenci()
                }
                .disabled(viewModel.isSavingKontrahenci)

                Button("Odznacz wszystkich") {
                    viewModel.deselectAllKontrahenci()
                }
                .disabled(viewModel.isSavingKontrahenci)

                Button {
                    Task {
                        await viewModel.fetchKontrahentAddressesFromIfirma(
                            username: username,
                            fakturaKey: fakturaKey
                        )
                    }
                } label: {
                    HStack(spacing: 4) {
                        if viewModel.isFetchingAddresses {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text("Pobierz adresy z ifirma")
                    }
                }
                .disabled(fakturaKey.isEmpty || viewModel.isFetchingAddresses || viewModel.isSavingKontrahenci)

                Button {
                    Task {
                        await viewModel.saveKontrahenciToIfirma(
                            username: username,
                            fakturaKey: fakturaKey
                        )
                    }
                } label: {
                    HStack(spacing: 4) {
                        if viewModel.isSavingKontrahenci {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text("Zapisz do ifirma (\(viewModel.selectedKontrahentCount))")
                    }
                }
                .disabled(
                    fakturaKey.isEmpty
                    || viewModel.isSavingKontrahenci
                    || viewModel.isFetchingAddresses
                    || viewModel.selectedKontrahentCount == 0
                )
            }

            Table(viewModel.kontrahentRows) {
                TableColumn("") { row in
                    Toggle("", isOn: Binding(
                        get: {
                            viewModel.kontrahentRows.first(where: { $0.id == row.id })?.selected ?? row.selected
                        },
                        set: { _ in
                            viewModel.toggleKontrahent(row)
                        }
                    ))
                    .toggleStyle(.checkbox)
                    .disabled(viewModel.isSavingKontrahenci)
                }
                .width(min: 30, ideal: 30)

                TableColumn("#") { row in
                    if let idx = viewModel.kontrahentRows.firstIndex(where: { $0.id == row.id }) {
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

                TableColumn("Ulica") { row in
                    TextField("", text: fieldBinding(for: row, keyPath: \.ulica, update: { newValue in
                        viewModel.updateKontrahentAddress(
                            id: row.id,
                            ulica: newValue,
                            kodPocztowy: row.kodPocztowy,
                            miejscowosc: row.miejscowosc
                        )
                    }))
                    .lineLimit(1)
                    .foregroundStyle(row.ulica.isEmpty ? .orange : .primary)
                    .disabled(viewModel.isSavingKontrahenci)
                }
                .width(min: 120, ideal: 160)

                TableColumn("Kod pocztowy") { row in
                    TextField("", text: fieldBinding(for: row, keyPath: \.kodPocztowy, update: { newValue in
                        viewModel.updateKontrahentAddress(
                            id: row.id,
                            ulica: row.ulica,
                            kodPocztowy: newValue,
                            miejscowosc: row.miejscowosc
                        )
                    }))
                    .foregroundStyle(row.kodPocztowy.isEmpty ? .orange : .primary)
                    .disabled(viewModel.isSavingKontrahenci)
                }
                .width(min: 70, ideal: 90)

                TableColumn("Miejscowosc") { row in
                    TextField("", text: fieldBinding(for: row, keyPath: \.miejscowosc, update: { newValue in
                        viewModel.updateKontrahentAddress(
                            id: row.id,
                            ulica: row.ulica,
                            kodPocztowy: row.kodPocztowy,
                            miejscowosc: newValue
                        )
                    }))
                    .foregroundStyle(row.miejscowosc.isEmpty ? .orange : .primary)
                    .disabled(viewModel.isSavingKontrahenci)
                }
                .width(min: 90, ideal: 120)

                TableColumn("Status") { row in
                    saveStatusView(row.saveStatus)
                }
                .width(min: 100, ideal: 150)
            }

            HStack {
                Button("Wstecz") {
                    viewModel.goBack()
                }
                .disabled(viewModel.isFetchingAddresses || viewModel.isSavingKontrahenci)

                Spacer()

                if !settingsConfigured {
                    Text("Skonfiguruj dane logowania w Ustawieniach (Cmd+,)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                Spacer()

                Button("Przygotuj rachunki") {
                    viewModel.buildRachunki()
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isFetchingAddresses || viewModel.isSavingKontrahenci)
            }
        }
        .padding()
    }

    private var settingsConfigured: Bool {
        !username.isEmpty && !fakturaKey.isEmpty
    }

    private func fieldBinding(
        for row: KontrahentRow,
        keyPath: KeyPath<KontrahentRow, String>,
        update: @escaping (String) -> Void
    ) -> Binding<String> {
        Binding(
            get: {
                guard let current = viewModel.kontrahentRows.first(where: { $0.id == row.id }) else {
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
    private func saveStatusView(_ status: SaveStatus) -> some View {
        switch status {
        case .idle:
            Label("---", systemImage: "circle")
                .foregroundStyle(.secondary)
        case .saving:
            HStack(spacing: 4) {
                ProgressView()
                    .controlSize(.small)
                Text("Zapisywanie...")
            }
        case .saved:
            Label("Zapisano", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .error(let msg):
            Label(msg, systemImage: "xmark.circle.fill")
                .foregroundStyle(.red)
                .lineLimit(2)
                .help(msg)
        }
    }
}
