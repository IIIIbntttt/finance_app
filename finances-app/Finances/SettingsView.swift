import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var startGel = ""
    @State private var startUsd = ""
    @State private var rate = ""
    @State private var payday = 5

    var body: some View {
        NavigationStack {
            Form {
                Section("Стартовые балансы") {
                    TextField("Старт ₾", text: $startGel).keyboardType(.decimalPad)
                    TextField("Старт $", text: $startUsd).keyboardType(.decimalPad)
                }
                Section("Параметры") {
                    TextField("Курс $ в ₾", text: $rate).keyboardType(.decimalPad)
                    Stepper("Зарплата \(payday)-го числа", value: $payday, in: 1...28)
                }
                Section {
                    Button("Выйти", role: .destructive) {
                        Task { await state.signOut(); dismiss() }
                    }
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                startGel = trimZero(state.settings.startGel)
                startUsd = trimZero(state.settings.startUsd)
                rate = trimZero(state.settings.defaultRate)
                payday = state.settings.paydayDom
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        Task {
                            await state.saveSettings(
                                startGel: parse(startGel),
                                startUsd: parse(startUsd),
                                rate: parse(rate, fallback: 2.7),
                                payday: payday
                            )
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private func parse(_ s: String, fallback: Double = 0) -> Double {
        Double(s.replacingOccurrences(of: ",", with: ".")) ?? fallback
    }

    private func trimZero(_ d: Double) -> String {
        d == d.rounded() ? String(Int(d)) : String(d)
    }
}
