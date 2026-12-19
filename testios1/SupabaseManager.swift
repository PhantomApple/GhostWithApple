//
//  SupabaseManager.swift
//  testios1
//
//  Created by Никита Кузин on 20.04.2025.
//

import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()
    let client: SupabaseClient
    private init() {
        client = SupabaseClient(
            supabaseURL: URL(string: "https://dbofstxgqiptvffcdwcz.supabase.co")!,
            supabaseKey: "sb_publishable_pOr3Wsa1z77aJn-WOUjNgw_FWtnwDNJ"
        )
    }

}
