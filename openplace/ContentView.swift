import SwiftUI

private enum TabCliente {
    case inicio
    case buscar
    case citas
    case perfil
}

struct ContentView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var tabSeleccionado: TabCliente = .inicio
    @State private var tabAnterior: TabCliente = .inicio
    @State private var tabPendiente: TabCliente?
    @State private var negocios: [BusinessModel] = []
    @State private var categorias: [Category] = []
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
                            categorias: categorias.isEmpty ? MockData.categories : categorias,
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
                    } else if !autenticado {
                        tabPendiente = nil
                        tabSeleccionado = .inicio
                        tabAnterior = .inicio
                        mostrarAcceso = false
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

                await MainActor.run {
                    categorias = categoriasCargadas
                    negocios = negociosCargados
                    cargandoInicio = false
                }
            } catch {
                await MainActor.run {
                    mensajeInicio = "No fue posible cargar los negocios por ahora."
                    cargandoInicio = false
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SessionViewModel(cargarSesionInicial: false))
}
