import SwiftUI

struct FlujoAccesoView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    var body: some View {
        NavigationStack {
            Group {
                if sesion.pantallaAutenticacion == .iniciarSesion {
                    LoginView()
                } else {
                    RegisterView()
                }
            }
        }
        .presentationDetents(
            sesion.pantallaAutenticacion == .iniciarSesion
            ? [.fraction(0.56)]
            : [.fraction(0.68)]
        )
    }
}

struct LoginView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var correo = ""
    @State private var contrasena = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Iniciar sesion")
                        .font(.system(size: 34, weight: .bold, design: .rounded))

                    Text("Entra para agendar y administrar tus citas.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                VStack(spacing: 16) {
                    AppTextField(title: "Correo electronico", text: $correo, icon: "envelope", keyboard: .emailAddress)
                    AppTextField(title: "Contrasena", text: $contrasena, icon: "lock", isSecure: true)
                }

                Button("Entrar") {
                    Task {
                        await sesion.iniciarSesion(correo: correo, contrasena: contrasena)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(sesion.estaCargando || correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || contrasena.isEmpty)

                HStack(spacing: 6) {
                    Text("No tienes cuenta?")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)

                    Button("Registrate") {
                        sesion.mostrarRegistro()
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
                    .disabled(sesion.estaCargando)
                }
                .frame(maxWidth: .infinity, alignment: .center)

                if let mensaje = sesion.mensajeError {
                    Text(mensaje)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(mensaje.contains("Cuenta creada") ? AppTheme.primary : AppTheme.danger)
                }

                if sesion.estaCargando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                }
            }
            .padding(24)
            .padding(.top, 20)
        }
        .background(AppTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: sesion.estaAutenticado) { _, autenticado in
            if autenticado {
                dismiss()
            }
        }
    }
}

struct RegisterView: View {
    @EnvironmentObject private var sesion: SessionViewModel

    @State private var nombreCompleto = ""
    @State private var correo = ""
    @State private var contrasena = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Crear cuenta")
                        .font(.system(size: 34, weight: .bold, design: .rounded))

                    Text("Registrate para agendar citas en tus negocios favoritos.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                VStack(spacing: 16) {
                    AppTextField(title: "Nombre completo", text: $nombreCompleto, icon: "person")
                    AppTextField(title: "Correo electronico", text: $correo, icon: "envelope", keyboard: .emailAddress)
                    AppTextField(title: "Contrasena", text: $contrasena, icon: "lock", isSecure: true)
                }

                Button("Continuar") {
                    Task {
                        await sesion.registrarse(
                            correo: correo,
                            contrasena: contrasena,
                            nombreCompleto: nombreCompleto
                        )
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(
                    sesion.estaCargando
                    || nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || contrasena.count < 6
                )

                HStack(spacing: 6) {
                    Text("Ya tienes cuenta?")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)

                    Button("Inicia sesion") {
                        sesion.mostrarInicioSesion()
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
                    .disabled(sesion.estaCargando)
                }
                .frame(maxWidth: .infinity, alignment: .center)

                if let mensaje = sesion.mensajeError {
                    Text(mensaje)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(mensaje.contains("Cuenta creada") ? AppTheme.primary : AppTheme.danger)
                }

                if sesion.estaCargando {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(AppTheme.primary)
                        Spacer()
                    }
                }
            }
            .padding(24)
            .padding(.top, 20)
        }
        .background(AppTheme.background)
        .navigationBarTitleDisplayMode(.inline)
    }
}
