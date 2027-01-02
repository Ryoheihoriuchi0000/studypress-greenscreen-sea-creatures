import Foundation

enum NotifyService {
    enum Kind: String {
        case friendRequest = "friend_request"
        case friendAccepted = "friend_accepted"
    }

    static func send(_ kind: Kind, to peer: String) async {
        guard let token = await AuthService.shared.idToken() else { return }

        var request = URLRequest(url: AppConfig.relayHTTPURL.appendingPathComponent("notify"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "idToken": token,
            "type": kind.rawValue,
            "to": peer,
        ])

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                print("[notify] サーバーが受け付けませんでした: \(http.statusCode)")
            }
        } catch {
            print("[notify] 送れませんでした: \(error.localizedDescription)")
        }
    }

    static func deleteAccount() async -> Bool {
        guard let token = await AuthService.shared.idToken() else { return false }

        var request = URLRequest(url: AppConfig.relayHTTPURL.appendingPathComponent("delete-account"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["idToken": token])

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            return (200...299).contains(http.statusCode)
        } catch {
            print("[delete] サーバーに頼めませんでした: \(error.localizedDescription)")
            return false
        }
    }
}
