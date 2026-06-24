import SwiftUI

struct HomeView: View {
    @EnvironmentObject var state: AppState
    @State private var showAdd = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            List {
                if let e = state.errorMessage {
                    Section {
                        Text(e).foregroundStyle(.red).font(.footnote)
                    }
                }

                Section {
                    HStack {
                        stat("Баланс ₾", "\(Int(state.balanceGEL.rounded()))")
                        stat("Баланс $", "\(Int(state.balanceUSD.rounded()))")
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Можно потратить сегодня")
                            .font(.caption).foregroundStyle(.secondary)
                        Text("\(Int(state.canSpendToday.rounded())) ₾")
                            .font(.largeTitle).bold()
                            .foregroundStyle(state.canSpendToday > 0 ? .green : .red)
                        Text("\(Int(max(0, state.balanceGEL).rounded())) ₾ ÷ \(state.daysToPayday) дн до \(state.settings.paydayDom)-го")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Последние операции") {
                    if state.transactions.isEmpty {
                        Text("Пока пусто").foregroundStyle(.secondary)
                    }
                    ForEach(state.transactions) { t in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.category ?? (t.kind == "income" ? "Доход" : "Трата"))
                                if let n = t.note, !n.isEmpty {
                                    Text(n).font(.caption).foregroundStyle(.secondary)
                                }
                                Text(t.occurredOn).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(t.kind == "income" ? "+" : "-")\(String(format: "%.2f", t.amount)) \(t.currency)")
                                .foregroundStyle(t.kind == "income" ? .green : .primary)
                        }
                    }
                    .onDelete { idx in
                        Task {
                            for i in idx { await state.deleteTransaction(state.transactions[i]) }
                        }
                    }
                }
            }
            .navigationTitle("Финансы")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) { AddTransactionView() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .refreshable { await state.loadAll() }
        }
    }

    func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2).bold()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
