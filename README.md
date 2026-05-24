# OpenPlace

OpenPlace es una aplicacion iOS desarrollada con SwiftUI para descubrir negocios de servicios, consultar su informacion y gestionar citas desde una experiencia pensada tanto para clientes como para propietarios.

La app usa Supabase para autenticacion, perfiles, negocios, servicios, horarios y citas. El flujo principal cambia segun el rol autenticado, mostrando una experiencia de exploracion para clientes y un panel de gestion para negocios.

## Alcance actual

### Cliente

- Explorar negocios sin iniciar sesion
- Buscar por nombre y categoria
- Ver detalle de negocio
- Consultar servicios y horarios
- Agendar citas
- Ver y cancelar sus citas
- Editar perfil

### Negocio

- Ver panel principal
- Revisar citas pendientes
- Aceptar o cancelar citas
- Administrar servicios
- Administrar horarios
- Editar informacion del negocio
- Editar perfil

## Categorias activas

Actualmente OpenPlace maneja estas categorias:

- Barberia
- Clinica
- Consultorio
- Estetica
- Spa
- Taller

## Negocios cargados en Supabase

Al momento, el proyecto ya cuenta con estos negocios en la base de datos:

- Don Morell | Barberia
- Karina Flores Estilista Profesional
- Masajes y Spa Tantra Paraiso
- Clinica Nova
- Consultorio Dental San Marcos
- Taller Ortega Express

## Cuentas demo

### Cuentas de negocio

Las cuentas de negocio activas en Supabase son:

| Negocio | Correo | Contraseña |
| --- | --- | --- |
| Don Morell \| Barberia | `donmorell@openplace.com` | `OpenPlace123` |
| Karina Flores Estilista Profesional | `karina@openplace.com` | `OpenPlace123` |
| Masajes y Spa Tantra Paraiso | `spa@openplace.com` | `OpenPlace123` |
| Clinica Nova | `clinicanova@openplace.com` | `OpenPlace123` |
| Consultorio Dental San Marcos | `consultorio@openplace.com` | `OpenPlace123` |
| Taller Ortega Express | `taller@openplace.com` | `OpenPlace123` |

### Cuentas de cliente

La app tambien puede probarse con cuentas cliente ya registradas en Supabase. Si necesitas documentarlas formalmente, conviene validarlas antes desde la app para asegurarte de que la contrasena usada en demo siga siendo la correcta.

## Estructura funcional

### Cliente

- Inicio
- Buscar
- Detalle de negocio
- Citas
- Perfil
- Login y registro por sheet

### Negocio

- Inicio
- Citas
- Servicios
- Horarios
- Perfil

## Backend

Supabase se usa para:

- autenticacion
- perfiles
- categorias
- negocios
- servicios
- horarios
- citas
- almacenamiento de imagenes

La configuracion principal del cliente esta en:

- `/Users/raulcn/IOS/openplace/openplace/Core/Supabase/SupabaseManager.swift`

## Stack tecnico

- Swift
- SwiftUI
- Xcode
- Supabase
- Swift Package Manager

Dependencia principal:

- `supabase-swift` `2.46.0`

## Requisitos

- macOS con Xcode compatible con el proyecto
- acceso a internet para dependencias y Supabase
- simulador o dispositivo iOS compatible

## Ejecucion

1. Abre `openplace.xcodeproj` en Xcode.
2. Espera a que Swift Package Manager resuelva dependencias.
3. Selecciona un simulador o dispositivo.
4. Ejecuta la app con `Run`.

## Notas de mantenimiento

- Si agregas nuevos negocios en Supabase y no tienen imagen, la app mostrara un placeholder visual.
- Los negocios nuevos ya pueden tener login real si se les crea usuario en Supabase Auth, se actualiza `profiles.role = business_owner` y se vincula `businesses.owner_id`.

## Autores

- Raul Chavira Narvaez
- Joseph Avila Toledo
