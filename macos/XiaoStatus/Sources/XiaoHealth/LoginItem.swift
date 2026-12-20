import Foundation

/// Copia de SMAppService.Status sin depender de ServiceManagement, para poder probarla.
public enum LoginItemStatus: Equatable {
    case notRegistered, enabled, requiresApproval, notFound, unknown
}

/// macOS guarda la ruta de la app al registrarla: tiene que estar en una carpeta estable.
public enum InstallLocation {
    public static func isApplications(_ bundlePath: String, home: String = NSHomeDirectory()) -> Bool {
        bundlePath.hasPrefix("/Applications/") || bundlePath.hasPrefix(home + "/Applications/")
    }
}

/// Qué se enseña en «Abrir al entrar en macOS» según lo leído del sistema.
public struct LoginItemView: Equatable {
    public let isOn: Bool
    public let canToggle: Bool
    public let text: String
    public let hint: String?

    public init(status: LoginItemStatus, inApplications: Bool) {
        isOn = status == .enabled || status == .requiresApproval
        // Desactivar se puede siempre; activar, solo desde Aplicaciones.
        canToggle = isOn || inApplications
        hint = canToggle ? nil
            : "Para activarla, mueve antes esta app a la carpeta Aplicaciones y ábrela desde allí. macOS recuerda la ubicación de la app."
        switch status {
        case .enabled: text = "Estado leído de macOS: activado."
        // .notFound es lo que macOS contesta si la app nunca se ha registrado (no hay registro todavía).
        case .notRegistered, .notFound: text = "Estado leído de macOS: desactivado."
        case .requiresApproval:
            text = "Estado leído de macOS: falta tu aprobación en Ajustes del Sistema → General → Ítems de inicio."
        case .unknown: text = "Estado leído de macOS: desconocido."
        }
    }

    /// Aviso si, después de pedir el cambio, macOS no lo refleja.
    public static func problem(wanted: Bool, status: LoginItemStatus) -> String? {
        let on = status == .enabled || status == .requiresApproval
        guard on != wanted else { return nil }
        return wanted ? "macOS no guardó el cambio: la app sigue sin abrirse al iniciar sesión."
            : "macOS no guardó el cambio: la app sigue en los ítems de inicio."
    }
}
