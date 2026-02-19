import SwiftUI

struct PatientChecklistView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Wybierz pacjentów")
                        .font(.title2)
                        .fontWeight(.semibold)

                    if let month = viewModel.visitMonth {
                        Text(month)
                            .font(.title3)
                            .foregroundStyle(.tint)
                    }
                }

                Spacer()

                Text("\(viewModel.selectedPatientCount) pacjentów, \(viewModel.selectedVisitCount) wizyt")
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Button("Zaznacz wszystkie") { viewModel.selectAll() }
                Button("Odznacz wszystkie") { viewModel.deselectAll() }
                Spacer()

                if let csv = viewModel.csvFileName {
                    Label(csv, systemImage: "person.crop.rectangle.stack")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            List(viewModel.patientGroups) { group in
                HStack {
                    Toggle(isOn: Binding(
                        get: { group.selected },
                        set: { _ in viewModel.togglePatient(group) }
                    )) {
                        HStack {
                            Text(group.name)
                                .frame(minWidth: 200, alignment: .leading)

                            Spacer()

                            Text("\(group.visits.count) wizyt")
                                .foregroundStyle(.secondary)
                                .frame(width: 80, alignment: .trailing)

                            Text(String(format: "%.2f PLN", group.totalAmount))
                                .fontWeight(.medium)
                                .frame(width: 120, alignment: .trailing)
                        }
                    }
                    .toggleStyle(.checkbox)
                }
            }

            HStack {
                Button("Wstecz") {
                    viewModel.goBack()
                }

                Spacer()

                Button("Dalej -- kontrahenci") {
                    viewModel.buildKontrahenci()
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.selectedPatientCount == 0)
            }
        }
        .padding()
    }
}
