import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct MainView: View {
    @StateObject var viewModel = AppViewModel()
    @State private var showXLSXHelp = false
    @State private var showCSVHelp = false

    var body: some View {
        Group {
            switch viewModel.step {
            case .upload:
                uploadView
            case .selectPatients:
                PatientChecklistView(viewModel: viewModel)
                    .frame(minWidth: 800, minHeight: 500)
            case .kontrahenci:
                KontrahenciView(viewModel: viewModel)
                    .frame(minWidth: 800, minHeight: 500)
            case .preview:
                RachunkiTableView(viewModel: viewModel)
                    .frame(minWidth: 800, minHeight: 500)
            }
        }
        .alert("Błąd", isPresented: $viewModel.showError) {
            Button("OK") {}
        } message: {
            Text(viewModel.errorMessage ?? "Nieznany błąd")
        }
    }

    private var uploadView: some View {
        VStack(spacing: 0) {
            Spacer()

            if let nsImage = AppIconLoader.load() {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 128, height: 128)
                    .shadow(radius: 8, y: 4)
            }

            Text("LogoFaktura")
                .font(.system(size: 28, weight: .bold))
                .padding(.top, 16)

            Text("Wersja 1.0")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 2)

            Spacer()
                .frame(height: 32)

            VStack(spacing: 1) {
                actionRow(
                    icon: "doc.badge.plus",
                    iconColor: .blue,
                    title: viewModel.excelFileName ?? "Importuj wizyty (XLSX)...",
                    subtitle: viewModel.excelFileName != nil
                        ? "\(viewModel.visits.count) wizyt załadowanych"
                        : "Eksport wizyt z ZnanyLekarz"
                ) {
                    pickExcelFile()
                }

                Divider()
                    .padding(.horizontal, 16)

                actionRow(
                    icon: "person.crop.rectangle.stack",
                    iconColor: .purple,
                    title: viewModel.csvFileName ?? "Importuj pacjentów (CSV)...",
                    subtitle: viewModel.csvFileName != nil
                        ? "\(viewModel.patientsDB.count) adresów załadowanych"
                        : "Opcjonalnie — adresy pacjentów"
                ) {
                    pickCSVFile()
                }
            }
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal, 20)

            if viewModel.excelFileName != nil {
                Spacer()
                    .frame(height: 16)

                Button {
                    viewModel.proceedToPatients()
                } label: {
                    Text("Dalej — wybierz pacjentów")
                        .frame(maxWidth: .infinity)
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)
                .padding(.horizontal, 20)
                .keyboardShortcut(.return, modifiers: [])
            }

            Spacer()
                .frame(height: 12)

            HStack(spacing: 12) {
                helpButton(isPresented: $showXLSXHelp) {
                    xlsxHelpContent
                }

                helpButton(isPresented: $showCSVHelp) {
                    csvHelpContent
                }
            }

            Spacer()
        }
        .frame(width: 380)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func actionRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(iconColor)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.body)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func helpButton<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        Button {
            isPresented.wrappedValue.toggle()
        } label: {
            Image(systemName: "questionmark.circle")
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .popover(isPresented: isPresented, arrowEdge: .bottom) {
            content()
        }
    }

    private var xlsxHelpContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plik wizyt XLSX")
                .font(.headline)

            Text("Eksport wizyt z panelu ZnanyLekarz w formacie Excel (.xlsx).")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("Wymagane kolumny:")
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 2) {
                ForEach([
                    "Data        — data wizyty (DD.MM.RRRR)",
                    "Pacjent     — imię i nazwisko",
                    "Usługi      — nazwa usługi (opcjonalnie)",
                    "Wartość     — kwota w PLN",
                ], id: \.self) { col in
                    Text(col)
                        .font(.system(.caption, design: .monospaced))
                }
            }

            Text("Plik musi zawierać wiersz nagłówkowy z nazwami kolumn.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding()
        .frame(width: 340)
    }

    private var csvHelpContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plik pacjentów CSV")
                .font(.headline)

            Text("Eksport pacjentów z ZnanyLekarz. Separator: średnik (;).")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("Służy do uzupełnienia adresów na rachunkach.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("Wymagane kolumny:")
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 2) {
                ForEach([
                    "first name          — imię",
                    "last name           — nazwisko",
                    "address street      — ulica",
                    "address number      — numer",
                    "address postal code — kod pocztowy",
                    "address city        — miasto",
                ], id: \.self) { col in
                    Text(col)
                        .font(.system(.caption, design: .monospaced))
                }
            }

            Text("Opcjonalnie: address neighborhood (zapasowy kod pocztowy).")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            Text("Bez tego pliku rachunki zostaną wystawione z pustym adresem.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(width: 380)
    }

    private func pickExcelFile() {
        let panel = NSOpenPanel()
        panel.title = "Wybierz plik XLSX"
        panel.allowedContentTypes = [UTType(filenameExtension: "xlsx") ?? .data]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            viewModel.importExcel(url: url)
        }
    }

    private func pickCSVFile() {
        let panel = NSOpenPanel()
        panel.title = "Wybierz plik CSV"
        panel.allowedContentTypes = [UTType(filenameExtension: "csv") ?? .commaSeparatedText]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            viewModel.importCSV(url: url)
        }
    }
}
