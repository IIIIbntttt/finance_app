import SwiftUI

struct AddTransactionView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var kind = "expense"
    @State private var amount = ""
    @State private var currency = "GEL"
    @State private var category = ""
    @State private var note = ""
    @State private var date = Date()

    private let expenseCats = ["Продукты", "Кафе", "Транспорт", "Жильё", "Здоровье",
                               "Собака", "Развлечения", "Покупки", "Подписки", "Прочее"]
    private let incomeCats = ["ЗП", "Бонус", "Прочее"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("Тип", selection: $kind) {
                    Text("Трата").tag("expense")
                    Text("Доход").tag("income")
                }
                .pickerStyle(.segmented)

                TextField("Сумма", text: $amount)
                    .keyboardType(.decimalPad)

                Picker("Валюта", selection: $currency) {
                    Text("₾ GEL").tag("GEL")
                    Text("$ USD").tag("USD")
                }
                .pickerStyle(.segmented)

                Picker("Категория", selection: $category) {
                    Text("Без категории").tag("")
                    ForEach(kind == "income" ? incomeCats : expenseCats, id: \.self) {
                        Text($0).tag($0)
                    }
                }

                DatePicker("Дата", selection: $date, displayedComponents: .date)
                TextField("Заметка", text: $note)
            }
            .navigationTitle("Новая операция")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        let amt = Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0
                        guard amt > 0 else { return }
                        Task {
                            await state.addTransaction(
                                kind: kind, amount: amt, currency: currency,
                                category: category.isEmpty ? nil : category,
                                note: note.isEmpty ? nil : note, date: date
                            )
                            dismiss()
                        }
                    }
                }
            }
        }
    }
}
