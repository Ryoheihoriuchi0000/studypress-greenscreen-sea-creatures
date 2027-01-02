import Foundation


// MARK: - 送信（クライアント → サーバー）

enum ClientEvent {
    case hello(uid: String, idToken: String?, ageBand: String, gender: String,
               displayName: String, avatarSymbol: String?,
               blocked: [String], resume: String?)

    var isHello: Bool {
        if case .hello = self { return true }
        return false
    }
    case queue(MatchFilter?)
    case cancelQueue
    case callFriend(to: String)
    case acceptMatch
    case declineMatch
    case message(id: String, text: String)
    case speaking(Bool)
    case tip(Tip)
    case bye
    case report(reason: String, transcript: [ReportLine])
    case block
    case ping
    case voice(VoiceSignal)

    var json: [String: Any] {
        switch self {
        case let .hello(uid, idToken, ageBand, gender, displayName, avatarSymbol, blocked, resume):
            var d: [String: Any] = ["t": "hello", "v": 1, "wallet": 1, "uid": uid, "blocked": blocked,
                                    "ageBand": ageBand, "gender": gender,
                                    "displayName": displayName]
            if let avatarSymbol { d["avatarSymbol"] = avatarSymbol }
            if let idToken { d["idToken"] = idToken }
            if let resume { d["resume"] = resume }
            return d
        case let .queue(filter):
            var d: [String: Any] = ["t": "queue"]
            if let filter { d["filter"] = filter.json }
            return d
        case .cancelQueue:
            return ["t": "cancel_queue"]
        case let .callFriend(to):
            return ["t": "call", "to": to]
        case .acceptMatch:
            return ["t": "accept_match"]
        case .declineMatch:
            return ["t": "decline_match"]
        case let .message(id, text):
            return ["t": "msg", "id": id, "text": text]
        case let .speaking(on):
            return ["t": "speaking", "on": on]
        case let .tip(tip):
            return ["t": "tip", "id": tip.rawValue]
        case .bye:
            return ["t": "bye"]
        case let .report(reason, transcript):
            return ["t": "report", "reason": reason,
                    "transcript": transcript.map(\.json)]
        case .block:
            return ["t": "block"]
        case .ping:
            return ["t": "ping"]
        case let .voice(signal):
            switch signal {
            case .request: return ["t": "voice_request"]
            case .accept: return ["t": "voice_accept"]
            case .decline: return ["t": "voice_decline"]
            case .end: return ["t": "voice_end"]
            case let .sdp(type, sdp): return ["t": "rtc_sdp", "type": type, "sdp": sdp]
            case let .ice(sdp, mLineIndex, mid):
                var d: [String: Any] = ["t": "rtc_ice", "sdp": sdp, "mline": Int(mLineIndex)]
                if let mid { d["mid"] = mid }
                return d
            }
        }
    }
}

struct ReportLine {
    let mine: Bool
    let text: String
    let at: Date

    var json: [String: Any] {
        ["mine": mine, "text": text, "at": Int(at.timeIntervalSince1970 * 1000)]
    }
}

// MARK: - 受信（サーバー → クライアント）

enum ServerEvent {
    case welcome(ads: Bool, adsEvery: Int)
    case waiting
    case queueFailed(String)
    case filterUsed(points: Int, free: Bool)
    case matched(peer: String, resume: String, glimpse: PeerGlimpse, direct: Bool,
                 needsConsent: Bool, ice: [AppConfig.IceServer])
    case matchWaiting
    case callStart
    case matchDeclined(mine: Bool)
    case resumed(peer: String, resume: String, glimpse: PeerGlimpse,
                 ice: [AppConfig.IceServer])
    case resumeFailed
    case message(id: String, text: String, at: Date)
    case speaking(Bool)
    case tip(Tip)
    case tipSent(Tip, points: Int)
    case tipFailed(reason: String, points: Int?)
    case peerGrace
    case peerBack
    case ended(reason: String)
    case pong
    case voice(VoiceSignal)
    case rejected(String)
    case callFailed(String)
    case callRinging
    case unknown(String)

    static func decode(_ raw: String) -> ServerEvent {
        guard
            let data = raw.data(using: .utf8),
            let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let t = obj["t"] as? String
        else { return .unknown(raw) }

        switch t {
        case "welcome":
            return .welcome(ads: obj["ads"] as? Bool ?? false,
                            adsEvery: obj["adsEvery"] as? Int ?? AppConfig.interstitialEveryNCalls)
        case "waiting":
            return .waiting
        case "queue_failed":
            return .queueFailed(obj["reason"] as? String ?? "")
        case "filter_used":
            guard let points = obj["points"] as? Int else { return .unknown(t) }
            return .filterUsed(points: points, free: obj["filterFree"] as? Bool ?? false)
        case "matched":
            let peer = obj["peer"] as? String ?? ""
            return .matched(peer: peer,
                            resume: obj["resume"] as? String ?? "",
                            glimpse: Self.glimpse(peer: peer, obj),
                            direct: obj["direct"] as? Bool ?? false,
                            needsConsent: obj["needsConsent"] as? Bool ?? false,
                            ice: Self.iceServers(obj))
        case "match_waiting":
            return .matchWaiting
        case "call_start":
            return .callStart
        case "match_declined":
            return .matchDeclined(mine: obj["mine"] as? Bool ?? false)
        case "resumed":
            let peer = obj["peer"] as? String ?? ""
            return .resumed(peer: peer,
                            resume: obj["resume"] as? String ?? "",
                            glimpse: Self.glimpse(peer: peer, obj),
                            ice: Self.iceServers(obj))
        case "resume_failed":
            return .resumeFailed
        case "msg":
            let ms = obj["at"] as? Double ?? Date().timeIntervalSince1970 * 1000
            return .message(id: obj["id"] as? String ?? UUID().uuidString,
                            text: obj["text"] as? String ?? "",
                            at: Date(timeIntervalSince1970: ms / 1000))
        case "speaking":
            return .speaking(obj["on"] as? Bool ?? false)
        case "tip":
            guard let tip = Tip(rawValue: obj["id"] as? String ?? "") else { return .unknown(t) }
            return .tip(tip)
        case "tip_sent":
            guard let tip = Tip(rawValue: obj["id"] as? String ?? ""),
                  let points = obj["points"] as? Int else { return .unknown(t) }
            return .tipSent(tip, points: points)
        case "tip_failed":
            return .tipFailed(reason: obj["reason"] as? String ?? "",
                              points: obj["points"] as? Int)
        case "peer_grace":
            return .peerGrace
        case "peer_back":
            return .peerBack
        case "ended":
            return .ended(reason: obj["reason"] as? String ?? "ended")
        case "pong":
            return .pong
        case "rejected":
            return .rejected(obj["reason"] as? String ?? "rejected")
        case "call_failed":
            return .callFailed(obj["reason"] as? String ?? "offline")
        case "call_ringing":
            return .callRinging
        case "voice_request":
            return .voice(.request)
        case "voice_accept":
            return .voice(.accept)
        case "voice_decline":
            return .voice(.decline)
        case "voice_end":
            return .voice(.end)
        case "rtc_sdp":
            return .voice(.sdp(type: obj["type"] as? String ?? "offer",
                               sdp: obj["sdp"] as? String ?? ""))
        case "rtc_ice":
            return .voice(.ice(sdp: obj["sdp"] as? String ?? "",
                               mLineIndex: Int32(obj["mline"] as? Int ?? 0),
                               mid: obj["mid"] as? String))
        default:
            return .unknown(t)
        }
    }

    private static func iceServers(_ obj: [String: Any]) -> [AppConfig.IceServer] {
        guard let raw = obj["ice"] as? [[String: Any]] else { return [] }
        return raw.compactMap { entry in
            guard let urls = entry["urls"] as? [String], !urls.isEmpty else { return nil }
            return AppConfig.IceServer(urls: urls,
                                       username: entry["username"] as? String,
                                       credential: entry["credential"] as? String)
        }
    }

    private static func glimpse(peer: String, _ obj: [String: Any]) -> PeerGlimpse {
        let raw = obj["avatarSymbol"] as? String
        let symbol = UserProfile.avatarSymbols.contains(raw ?? "") ? raw : nil
        let deco = Deco(wire: obj["deco"] as? [String: Any])
        return PeerGlimpse(
            uid: peer,
            ageBand: obj["ageBand"] as? String ?? "非公開",
            gender: Gender(rawValue: obj["gender"] as? String ?? "") ?? .undisclosed,
            displayName: obj["displayName"] as? String ?? "",
            avatarSymbol: symbol,
            deco: deco,
            acceptsTips: obj["tips"] as? Bool ?? false
        )
    }
}
