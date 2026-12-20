import AppKit
import ServiceManagement
import SwiftUI
import XiaoHealth

/// Estado de la app. Solo hace GET /api/health; nunca envía órdenes ni toca el servicio.
@MainActor
final class StatusModel: ObservableObject {
    @Published var state: HealthState = .checking
    @Published var lastChecked: Date?
    private let checker = HealthChecker()
    private var timer: Timer?
    private var inFlight = false

    init() {
        Task { await refresh() }
        timer = Timer.scheduledTimer(withTimeInterval: XiaoEndpoint.pollInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.refresh() }
        }
    }

    func refresh() async {
        guard !inFlight else { return }
        inFlight = true
        state = .checking
        state = await checker.check()
        lastChecked = Date()
        inFlight = false
    }
}

/// Abrir al iniciar sesión: solo afecta a ESTA app. Nunca se registra sin que la persona lo marque.
@MainActor
final class LoginItemModel: ObservableObject {
    @Published var view = LoginItemModel.read()
    @Published var error: String?

    private static func status() -> LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .notRegistered: return .notRegistered
        case .enabled: return .enabled
        case .requiresApproval: return .requiresApproval
        case .notFound: return .notFound
        @unknown default: return .unknown
        }
    }

    private static func read() -> LoginItemView {
        LoginItemView(status: status(), inApplications: InstallLocation.isApplications(Bundle.main.bundlePath))
    }

    func reload() { view = Self.read() }

    func set(_ on: Bool) {
        error = nil
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            error = LoginItemView.problem(wanted: on, status: Self.status())
        } catch {
            self.error = "macOS no permitió el cambio: \(error.localizedDescription)"
        }
        reload()
    }
}

enum Tab: String, CaseIterable, Identifiable {
    case estado = "Estado", uso = "Cómo usar", ordenes = "Órdenes", inicio = "Inicio"
    var id: String { rawValue }
}

struct ContentView: View {
    @ObservedObject var model: StatusModel
    @StateObject private var login = LoginItemModel()
    @State private var tab: Tab = .estado

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Sección", selection: $tab) {
                ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            switch tab {
            case .estado: statusTab
            case .uso: usageTab
            case .ordenes: ordersTab
            case .inicio: loginTab
            }
            Divider()
            Button("Salir de esta app") { NSApplication.shared.terminate(nil) }
        }
        .padding(14)
        .frame(width: 360)
        .onAppear { login.reload(); Task { await model.refresh() } }
    }

    private var statusTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(HealthText.title(model.state), systemImage: HealthText.symbolName(model.state)).font(.headline)
            Text(HealthText.detail(model.state)).fixedSize(horizontal: false, vertical: true)
            if let at = model.lastChecked {
                Text("Última comprobación: \(at.formatted(date: .omitted, time: .standard))").font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Button("Abrir el panel") { NSWorkspace.shared.open(XiaoEndpoint.dashboardURL) }
                Button("Comprobar ahora") { Task { await model.refresh() } }
            }
        }
    }

    private var usageTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Cómo usar esta app").font(.headline)
            Text("""
            • El ícono de la barra de menús muestra si el panel de Xiao contesta: ✓ responde, ⚠ no responde, … comprobando.
            • «Abrir el panel» lo abre en tu navegador (http://127.0.0.1:8120).
            • Se comprueba cada \(Int(XiaoEndpoint.pollInterval)) segundos; también puedes pulsar «Comprobar ahora».
            • Esta app solo lee. No envía órdenes al robot ni inicia, detiene o configura el servicio de Xiao.
            • Si dice «no responde», mira el motivo que aparece: una conexión fallida no prueba que Xiao esté apagado.
            """).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var ordersTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Órdenes recibidas").font(.headline)
            Text("""
            No disponible. El servicio de Xiao no guarda ni ofrece una lista de las órdenes que recibe, \
            así que esta app no muestra ninguna para no inventarla. (El historial de limpiezas del panel es \
            otra cosa: son limpiezas del robot, no órdenes recibidas.)
            """).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var loginTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Abrir al entrar en macOS").font(.headline)
            Toggle("Abrir esta app al iniciar sesión", isOn: Binding(get: { login.view.isOn }, set: { login.set($0) }))
                .disabled(!login.view.canToggle)
            Text(login.view.text).font(.caption)
            if let hint = login.view.hint {
                Label(hint, systemImage: "info.circle").font(.caption).fixedSize(horizontal: false, vertical: true)
            }
            if let error = login.error { Text(error).font(.caption).foregroundStyle(.red) }
            Text("Afecta solo a esta app de la barra de menús. No cambia cómo ni cuándo se inicia el servicio de Xiao.")
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

@main
struct XiaoStatusApp: App {
    @StateObject private var model = StatusModel()

    var body: some Scene {
        MenuBarExtra {
            ContentView(model: model)
        } label: {
            // Forma (ícono) + texto corto: no depende solo del color.
            Label(HealthText.title(model.state), systemImage: HealthText.symbolName(model.state))
                .labelStyle(.titleAndIcon)
        }
        .menuBarExtraStyle(.window)
    }
}
