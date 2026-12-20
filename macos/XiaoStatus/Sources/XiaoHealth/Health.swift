import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Dirección fija de la comprobación ligera del panel de xiao (solo lectura, sin token).
public enum XiaoEndpoint {
    public static let port = 8120
    public static let healthURL = URL(string: "http://127.0.0.1:\(port)/api/health")!
    public static let dashboardURL = URL(string: "http://127.0.0.1:\(port)/")!
    /// Tiempo límite de cada comprobación.
    public static let timeout: TimeInterval = 3
    /// Pausa entre comprobaciones automáticas (sin sondeo agresivo).
    public static let pollInterval: TimeInterval = 30
}

/// Por qué falló un intento de conexión (solo lo que sabemos con certeza).
public enum ProbeFailure: Error, Equatable {
    case connectionRefused
    case timedOut
    case other(String)

    public init(urlErrorCode code: URLError.Code, description: String) {
        switch code {
        case .cannotConnectToHost: self = .connectionRefused
        case .timedOut: self = .timedOut
        default: self = .other(description)
        }
    }
}

public struct HTTPReply: Equatable {
    public let status: Int
    public let body: Data
    public init(status: Int, body: Data) {
        self.status = status
        self.body = body
    }
}

public typealias ProbeOutcome = Result<HTTPReply, ProbeFailure>

public enum NotRespondingReason: Equatable {
    case connectionRefused
    case timedOut
    case httpError(Int)
    case unexpectedBody
    case other(String)
}

/// Los tres estados honestos. «No responde» nunca significa «detenido».
public enum HealthState: Equatable {
    case checking
    case responding
    case notResponding(NotRespondingReason)
}

public enum HealthEvaluator {
    /// Decide el estado a partir del resultado de GET /api/health.
    /// El servicio devuelve `{"status": "ok", "ts": <entero>}` con código 200.
    public static func evaluate(_ outcome: ProbeOutcome) -> HealthState {
        switch outcome {
        case .failure(.connectionRefused): return .notResponding(.connectionRefused)
        case .failure(.timedOut): return .notResponding(.timedOut)
        case .failure(.other(let text)): return .notResponding(.other(text))
        case .success(let reply):
            guard reply.status == 200 else { return .notResponding(.httpError(reply.status)) }
            guard let object = try? JSONSerialization.jsonObject(with: reply.body) as? [String: Any],
                  object["status"] as? String == "ok"
            else { return .notResponding(.unexpectedBody) }
            return .responding
        }
    }
}

/// Textos en español sencillo. Separados de la interfaz para poder probarlos.
public enum HealthText {
    public static func title(_ state: HealthState) -> String {
        switch state {
        case .checking: return "Comprobando…"
        case .responding: return "Xiao responde"
        case .notResponding: return "Xiao no responde"
        }
    }

    /// Forma + texto además del color (no se depende solo del color).
    public static func symbolName(_ state: HealthState) -> String {
        switch state {
        case .checking: return "ellipsis.circle"
        case .responding: return "checkmark.circle.fill"
        case .notResponding: return "exclamationmark.triangle.fill"
        }
    }

    public static func detail(_ state: HealthState) -> String {
        switch state {
        case .checking:
            return "Preguntando al panel de Xiao…"
        case .responding:
            return "El panel contestó correctamente. Esto no prueba que el robot esté conectado."
        case .notResponding(let reason):
            return reasonText(reason) + " Esto no demuestra que Xiao esté apagado: solo que no hubo una respuesta válida."
        }
    }

    public static func reasonText(_ reason: NotRespondingReason) -> String {
        switch reason {
        case .connectionRefused:
            return "La conexión fue rechazada en el puerto \(XiaoEndpoint.port)."
        case .timedOut:
            return "No hubo respuesta en \(Int(XiaoEndpoint.timeout)) segundos."
        case .httpError(let code):
            return "El servicio contestó con el código \(code)."
        case .unexpectedBody:
            return "El servicio contestó, pero con un contenido que no esperábamos."
        case .other(let text):
            return "No se pudo conectar (\(text))."
        }
    }
}

public protocol HealthTransport {
    func get(_ url: URL, timeout: TimeInterval) async -> ProbeOutcome
}

/// Una sola petición GET, sin caché, sin cookies, sin reintentos.
public struct URLSessionTransport: HealthTransport {
    public init() {}

    public func get(_ url: URL, timeout: TimeInterval) async -> ProbeOutcome {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.waitsForConnectivity = false
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .failure(.other("respuesta no HTTP")) }
            return .success(HTTPReply(status: http.statusCode, body: data))
        } catch let error as URLError {
            return .failure(ProbeFailure(urlErrorCode: error.code, description: error.localizedDescription))
        } catch {
            return .failure(.other(error.localizedDescription))
        }
    }
}

public struct HealthChecker {
    let transport: HealthTransport
    public init(transport: HealthTransport = URLSessionTransport()) { self.transport = transport }

    public func check() async -> HealthState {
        HealthEvaluator.evaluate(await transport.get(XiaoEndpoint.healthURL, timeout: XiaoEndpoint.timeout))
    }
}
