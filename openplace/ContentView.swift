import SwiftUI

private enum TabCliente {
    case inicio
    case buscar
    case citas
    case perfil
}

struct ContentView: View {
    @EnvironmentObject private var sesion: SessionViewModel
    @Environment(\.scenePhase) private var scenePhase

    @State private var tabSeleccionado: TabCliente = .inicio
    @State private var tabAnterior: TabCliente = .inicio
    @State private var tabPendiente: TabCliente?
    @State private var negocios: [BusinessModel] = []
    @State private var categorias: [Category] = []
    @State private var horariosResumenPorNegocio: [String: [String]] = [:]
    @State private var cargandoInicio = false
    @State private var mensajeInicio: String?
    @State private var mostrarAcceso = false

    var body: some View {
        Group {
            if sesion.estaAutenticado && sesion.rolActual == .businessOwner {
                BusinessTabView()
            } else {
                TabView(selection: $tabSeleccionado) {
                    NavigationStack {
                        InicioView(
                            negocios: negocios.isEmpty ? MockData.businesses : negocios,
                            categorias: categorias.isEmpty ? categoriasConExtra(base: MockData.categories) : categorias,
                            horariosResumenPorNegocio: horariosResumenPorNegocio,
                            estaCargando: cargandoInicio,
                            mensajeError: mensajeInicio,
                            esInvitado: !sesion.estaAutenticado
                        )
                    }
                    .tabItem {
                        Label("Inicio", systemImage: "house")
                    }
                    .tag(TabCliente.inicio)

                    NavigationStack {
                        BuscarView(
                            negocios: negocios.isEmpty ? MockData.businesses : negocios,
                            esInvitado: !sesion.estaAutenticado
                        )
                    }
                    .tabItem {
                        Label("Buscar", systemImage: "magnifyingglass")
                    }
                    .tag(TabCliente.buscar)

                    NavigationStack {
                        CitasView()
                    }
                    .tabItem {
                        Label("Citas", systemImage: "calendar")
                    }
                    .tag(TabCliente.citas)

                    NavigationStack {
                        PerfilClienteView()
                    }
                    .tabItem {
                        Label("Perfil", systemImage: "person.crop.circle")
                    }
                    .tag(TabCliente.perfil)
                }
                .tint(AppTheme.primary)
                .sheet(isPresented: $mostrarAcceso) {
                    FlujoAccesoView()
                        .environmentObject(sesion)
                        .presentationDragIndicator(.visible)
                }
                .onAppear {
                    cargarInicioSiHaceFalta()
                    sincronizarNotificacionesClienteSiHaceFalta()
                }
                .onChange(of: tabSeleccionado) { _, nuevoTab in
                    protegerTabs(nuevoTab)
                }
                .onChange(of: sesion.estaAutenticado) { _, autenticado in
                    if autenticado, let tabPendiente {
                        tabSeleccionado = tabPendiente
                        tabAnterior = tabPendiente
                        self.tabPendiente = nil
                        mostrarAcceso = false
                        sincronizarNotificacionesClienteSiHaceFalta()
                    } else if autenticado {
                        sincronizarNotificacionesClienteSiHaceFalta()
                    } else if !autenticado {
                        tabPendiente = nil
                        tabSeleccionado = .inicio
                        tabAnterior = .inicio
                        mostrarAcceso = false
                    }
                }
                .onChange(of: scenePhase) { _, nuevoEstado in
                    if nuevoEstado == .active {
                        sincronizarNotificacionesClienteSiHaceFalta()
                    }
                }
            }
        }
    }

    private func protegerTabs(_ nuevoTab: TabCliente) {
        guard !sesion.estaAutenticado else {
            tabAnterior = nuevoTab
            return
        }

        if nuevoTab == .citas || nuevoTab == .perfil {
            sesion.mostrarInicioSesion()
            tabPendiente = nuevoTab
            tabSeleccionado = tabAnterior
            mostrarAcceso = true
        } else {
            tabAnterior = nuevoTab
        }
    }

    private func cargarInicioSiHaceFalta() {
        guard negocios.isEmpty, !cargandoInicio else { return }

        cargandoInicio = true
        mensajeInicio = nil

        Task {
            do {
                let categoriasCargadas = try await SupabaseManager.shared.obtenerCategorias()
                let negociosCargados = try await SupabaseManager.shared.obtenerNegocios()
                let horariosResumen = await cargarResumenHorarios(negocios: negociosCargados)

                await MainActor.run {
                    categorias = categoriasConExtra(base: categoriasCargadas)
                    negocios = negociosCargados
                    horariosResumenPorNegocio = horariosResumen
                    cargandoInicio = false
                }
            } catch {
                await MainActor.run {
                    categorias = categoriasConExtra(base: MockData.categories)
                    horariosResumenPorNegocio = [:]
                    mensajeInicio = "No fue posible cargar los negocios por ahora."
                    cargandoInicio = false
                }
            }
        }
    }

    private func sincronizarNotificacionesClienteSiHaceFalta() {
        guard
            sesion.estaAutenticado,
            sesion.rolActual == .customer,
            let usuarioId = sesion.usuarioActual?.id.uuidString
        else {
            return
        }

        Task {
            do {
                let citas = try await SupabaseManager.shared.obtenerCitasCliente(clienteId: usuarioId)
                await LocalNotificationManager.shared.sincronizarRecordatorios(citas: citas)
                await InAppNotificationStore.shared.sincronizarCambiosDeEstado(citas: citas)
            } catch {
                // Ignorar fallos puntuales para no interrumpir la experiencia de inicio.
            }
        }
    }

    private func categoriasConExtra(base: [Category]) -> [Category] {
        let categoriaExtra = Category(
            id: "cat-extra-veterinaria",
            name: "Veterinaria",
            icon: "pawprint"
        )

        if base.contains(where: { $0.id == categoriaExtra.id || $0.name == categoriaExtra.name }) {
            return base
        }

        return base + [categoriaExtra]
    }

    private func cargarResumenHorarios(negocios: [BusinessModel]) async -> [String: [String]] {
        await withTaskGroup(of: (String, [String]).self) { group in
            for negocio in negocios {
                group.addTask {
                    let horarios = (try? await SupabaseManager.shared.obtenerHorarios(negocioId: negocio.id)) ?? []
                    let servicios = (try? await SupabaseManager.shared.obtenerServicios(negocioId: negocio.id)) ?? []
                    let slots = resumenHorariosHoy(horarios: horarios, servicios: servicios)

                    return (negocio.id, Array(slots.prefix(4)))
                }
            }

            var resultado: [String: [String]] = [:]
            for await (negocioId, slots) in group {
                resultado[negocioId] = slots
            }
            return resultado
        }
    }

    private func resumenHorariosHoy(horarios: [BusinessHour], servicios: [BusinessService]) -> [String] {
        let diaActual = diaDeNegocio(from: Date())

        guard
            let horarioHoy = horarios.first(where: { $0.dayOfWeek == diaActual && $0.isAvailable })
        else {
            return []
        }

        let duracionBase = servicios
            .filter(\.isActive)
            .map(\.durationMinutes)
            .min() ?? 60

        return generarHorasPreview(
            apertura: horarioHoy.openTime,
            cierre: horarioHoy.closeTime,
            duracion: duracionBase,
            fecha: Date()
        )
    }

    private func generarHorasPreview(apertura: String, cierre: String, duracion: Int, fecha: Date) -> [String] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"

        guard
            let inicio = formatter.date(from: apertura),
            let fin = formatter.date(from: cierre)
        else {
            return []
        }

        let calendario = Calendar.current
        var resultado: [String] = []
        var actual = inicio

        while actual < fin {
            let finalServicio = calendario.date(byAdding: .minute, value: duracion, to: actual) ?? actual
            if finalServicio <= fin {
                let textoHora = formatter.string(from: actual)
                if horarioDisponibleEnTiempoReal(textoHora, en: fecha) {
                    resultado.append(textoHora)
                }
            }
            actual = calendario.date(byAdding: .minute, value: 30, to: actual) ?? fin
        }

        return Array(resultado.prefix(4))
    }

    private func diaDeNegocio(from fecha: Date) -> Int {
        let weekday = Calendar.current.component(.weekday, from: fecha)
        return (weekday + 6) % 7
    }

    private func horarioDisponibleEnTiempoReal(_ hora: String, en fecha: Date) -> Bool {
        combinar(fecha: fecha, hora: hora) > Date().addingTimeInterval(300)
    }

    private func combinar(fecha: Date, hora: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"

        let calendario = Calendar.current
        let fechaHora = formatter.date(from: hora) ?? fecha
        let componentes = calendario.dateComponents([.hour, .minute], from: fechaHora)

        return calendario.date(
            bySettingHour: componentes.hour ?? 9,
            minute: componentes.minute ?? 0,
            second: 0,
            of: fecha
        ) ?? fecha
    }
}

#Preview {
    ContentView()
        .environmentObject(SessionViewModel(cargarSesionInicial: false))
}
