import Foundation
import Supabase

// Единый клиент Supabase на всё приложение.
let supabase = SupabaseClient(
    supabaseURL: URL(string: SupabaseConfig.url)!,
    supabaseKey: SupabaseConfig.anonKey
)
