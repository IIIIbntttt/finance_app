import Foundation

// Строка транзакции, как приходит из Supabase.
struct Transaction: Identifiable, Codable, Hashable {
    let id: UUID
    let occurredOn: String   // формат yyyy-MM-dd
    let kind: String         // expense | income
    let amount: Double
    let currency: String     // GEL | USD
    let category: String?
    let note: String?

    enum CodingKeys: String, CodingKey {
        case id
        case occurredOn = "occurred_on"
        case kind, amount, currency, category, note
    }
}

// Payload для вставки новой транзакции (snake_case под колонки БД).
struct NewTransaction: Encodable {
    let occurred_on: String
    let kind: String
    let amount: Double
    let currency: String
    let category: String?
    let note: String?
    let user_id: String
}

// Настройки пользователя.
struct Settings: Codable {
    var startGel: Double
    var startUsd: Double
    var defaultRate: Double
    var paydayDom: Int

    enum CodingKeys: String, CodingKey {
        case startGel = "start_gel"
        case startUsd = "start_usd"
        case defaultRate = "default_rate"
        case paydayDom = "payday_dom"
    }
}

// Payload для записи настроек (upsert по user_id).
struct SettingsUpsert: Encodable {
    let user_id: String
    let start_gel: Double
    let start_usd: Double
    let default_rate: Double
    let payday_dom: Int
}
