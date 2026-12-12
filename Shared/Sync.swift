import Foundation
import WatchConnectivity

/// Ponte iPhone ⇄ relógio.
/// - iPhone → relógio: `updateApplicationContext` com os treinos e as últimas cargas (sempre a versão mais recente).
/// - relógio → iPhone: `transferUserInfo` com cada treino concluído (fica na fila até entregar, mesmo sem conexão).
final class Sync: NSObject, WCSessionDelegate {
    static let shared = Sync()

    /// Relógio: chegou um pacote novo do iPhone.
    var onPayload: ((WatchPayload) -> Void)?
    /// iPhone: chegou um treino feito no relógio.
    var onSession: ((WorkoutSession) -> Void)?
    /// iPhone: o relógio pediu os dados agora.
    var payloadProvider: (() -> WatchPayload)?
    /// Os dois: mudou o treino em andamento no outro aparelho.
    var onLive: ((LiveWorkout) -> Void)?

    /// Último contexto enviado (pacote de treinos + treino em andamento juntos).
    private var context: [String: Any] = [:]

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: envio

    func push(_ payload: WatchPayload) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        #if os(iOS)
        guard WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        #endif
        guard let data = try? encoder.encode(payload) else { return }
        updateContext("payload", data)
    }

    private func updateContext(_ key: String, _ data: Data) {
        context[key] = data
        try? WCSession.default.updateApplicationContext(context)
    }

    /// Treino em andamento: mensagem direta (na hora) quando o outro aparelho está acessível,
    /// e também no contexto, que chega assim que ele abrir o app.
    func sendLive(_ l: LiveWorkout) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              let data = try? encoder.encode(l) else { return }
        #if os(iOS)
        guard WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        #endif
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(["live": data], replyHandler: nil, errorHandler: nil)
        }
        updateContext("live", data)
    }

    func send(_ session: WorkoutSession) {
        guard WCSession.isSupported(), let data = try? encoder.encode(session) else { return }
        WCSession.default.transferUserInfo(["session": data])
    }

    /// Relógio: pede ao iPhone a versão mais nova (quando o iPhone está por perto).
    func requestPayload() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated, WCSession.default.isReachable else { return }
        WCSession.default.sendMessage(["request": "payload"], replyHandler: { [weak self] reply in
            self?.handle(reply)
        }, errorHandler: nil)
    }

    // MARK: recebimento

    private func handle(_ dict: [String: Any]) {
        if let data = dict["payload"] as? Data, let p = try? decoder.decode(WatchPayload.self, from: data) {
            DispatchQueue.main.async { self.onPayload?(p) }
        }
        if let data = dict["session"] as? Data, let s = try? decoder.decode(WorkoutSession.self, from: data) {
            DispatchQueue.main.async { self.onSession?(s) }
        }
        if let data = dict["live"] as? Data, let l = try? decoder.decode(LiveWorkout.self, from: data) {
            DispatchQueue.main.async { self.onLive?(l) }
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        handle(session.receivedApplicationContext)
        #if os(watchOS)
        DispatchQueue.main.async { self.requestPayload() }
        #else
        DispatchQueue.main.async { if let p = self.payloadProvider?() { self.push(p) } }
        #endif
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) { handle(applicationContext) }
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) { handle(userInfo) }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { handle(message) }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        #if os(iOS)
        if message["request"] as? String == "payload" {
            DispatchQueue.main.async {
                if let p = self.payloadProvider?(), let data = try? self.encoder.encode(p) { replyHandler(["payload": data]) }
                else { replyHandler([:]) }
            }
            return
        }
        #endif
        replyHandler([:])
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
    func sessionWatchStateDidChange(_ session: WCSession) {
        DispatchQueue.main.async { if let p = self.payloadProvider?() { self.push(p) } }
    }
    #endif
}

/// Salva e lê structs em JSON na pasta Documentos do app.
enum JSONFile {
    static func url(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
    }
    static func load<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: url(name)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
    static func save<T: Encodable>(_ value: T, _ name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url(name), options: .atomic)
    }
}
