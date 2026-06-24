import Foundation
import Supabase

@MainActor
final class AppState: ObservableObject {
    @Published var userId: UUID?
    @Published var transactions: [Transaction] = []
    @Published var settings = Settings(startGel: 0, startUsd: 0, defaultRate: 2.7, paydayDom: 5)
    @Published var errorMessage: String?
    @Published var loading = false

    // ---------- АВТОРИЗАЦИЯ ----------
    func bootstrap() async {
        do {
            let session = try await supabase.auth.session
            userId = session.user.id
            await loadAll()
        } catch {
            userId = nil
        }
    }

    func signIn(email: String, password: String) async {
        await run {
            let session = try await supabase.auth.signIn(email: email, password: password)
            self.userId = session.user.id
            await self.ensureSettings()
            await self.loadAll()
        }
    }

    func signUp(email: String, password: String) async {
        await run {
            _ = try await supabase.auth.signUp(email: email, password: password)
            // Если подтверждение почты выключено, сессия появится сразу.
            if let session = try? await supabase.auth.session {
                self.userId = session.user.id
                await self.ensureSettings()
                await self.loadAll()
            } else {
                self.errorMessage = "Аккаунт создан. Если включено подтверждение почты, подтверди адрес и войди."
            }
        }
    }

    func signOut() async {
        try? await supabase.auth.signOut()
        userId = nil
        transactions = []
    }

    // ---------- ДАННЫЕ ----------
    func loadAll() async {
        do {
            let rows: [Transaction] = try await supabase
                .from("transactions")
                .select()
                .order("occurred_on", ascending: false)
                .order("created_at", ascending: false)
                .execute()
                .value
            self.transactions = rows
            await loadSettings()
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func loadSettings() async {
        do {
            let rows: [Settings] = try await supabase
                .from("settings")
                .select()
                .limit(1)
                .execute()
                .value
            if let s = rows.first { self.settings = s }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func ensureSettings() async {
        guard let uid = userId else { return }
        do {
            let rows: [Settings] = try await supabase
                .from("settings").select().limit(1).execute().value
            if rows.isEmpty {
                let payload = SettingsUpsert(user_id: uid.uuidString,
                                             start_gel: 0, start_usd: 0,
                                             default_rate: 2.7, payday_dom: 5)
                try await supabase.from("settings").insert(payload).execute()
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func addTransaction(kind: String, amount: Double, currency: String,
                        category: String?, note: String?, date: Date) async {
        guard let uid = userId else { return }
        let payload = NewTransaction(
            occurred_on: Self.dateString(date),
            kind: kind, amount: amount, currency: currency,
            category: category, note: note, user_id: uid.uuidString
        )
        do {
            try await supabase.from("transactions").insert(payload).execute()
            await loadAll()
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteTransaction(_ t: Transaction) async {
        do {
            try await supabase.from("transactions").delete().eq("id", value: t.id.uuidString).execute()
            await loadAll()
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func saveSettings(startGel: Double, startUsd: Double, rate: Double, payday: Int) async {
        guard let uid = userId else { return }
        let payload = SettingsUpsert(user_id: uid.uuidString,
                                     start_gel: startGel, start_usd: startUsd,
                                     default_rate: rate, payday_dom: payday)
        do {
            try await supabase.from("settings").upsert(payload).execute()
            await loadSettings()
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    // ---------- РАСЧЁТЫ ----------
    var balanceGEL: Double {
        var b = settings.startGel
        for t in transactions where t.currency == "GEL" {
            b += (t.kind == "income") ? t.amount : -t.amount
        }
        return b
    }

    var balanceUSD: Double {
        var b = settings.startUsd
        for t in transactions where t.currency == "USD" {
            b += (t.kind == "income") ? t.amount : -t.amount
        }
        return b
    }

    // Число дней от сегодня до ближайшей зарплаты (день payday_dom).
    var daysToPayday: Int {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: Date())
        let comps = cal.dateComponents([.year, .month, .day], from: today)
        let dom = settings.paydayDom
        var targetComps = DateComponents()
        targetComps.day = dom
        if let day = comps.day, day < dom {
            targetComps.year = comps.year
            targetComps.month = comps.month
        } else {
            targetComps.year = comps.year
            targetComps.month = (comps.month ?? 1) + 1   // Calendar нормализует переход года
        }
        guard let target = cal.date(from: targetComps) else { return 1 }
        let days = cal.dateComponents([.day], from: today, to: target).day ?? 1
        return max(1, days)
    }

    var canSpendToday: Double {
        max(0, balanceGEL) / Double(daysToPayday)
    }

    // ---------- ВСПОМОГАТЕЛЬНОЕ ----------
    private func run(_ work: @escaping () async throws -> Void) async {
        loading = true
        errorMessage = nil
        do { try await work() } catch { errorMessage = error.localizedDescription }
        loading = false
    }

    static func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
