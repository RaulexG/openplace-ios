import Foundation

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case customer
    case businessOwner = "business_owner"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .customer:
            return "Cliente"
        case .businessOwner:
            return "Negocio"
        }
    }

    var subtitle: String {
        switch self {
        case .customer:
            return "Explora negocios y agenda citas."
        case .businessOwner:
            return "Administra servicios, horarios y citas."
        }
    }
}

enum AppointmentStatus: String, Codable, CaseIterable, Identifiable {
    case pending
    case confirmed
    case cancelled

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pending:
            return "Pendiente"
        case .confirmed:
            return "Aceptada"
        case .cancelled:
            return "Cancelada"
        }
    }
}

struct Profile: Identifiable, Codable {
    let id: String
    var fullName: String
    var email: String
    var phone: String?
    var avatarURL: String?
    var role: UserRole
    var createdAt: Date
    var updatedAt: Date?
}

struct Category: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let icon: String
}

struct BusinessModel: Identifiable, Codable, Hashable {
    let id: String
    let ownerId: String
    let categoryId: String
    let name: String
    let categoryName: String
    let city: String
    let address: String
    let description: String
    let phone: String
    let imageURL: String?
    let imageName: String
    let rating: Double
    let isActive: Bool
}

struct BusinessService: Identifiable, Codable, Hashable {
    let id: String
    let businessId: String
    let name: String
    let durationMinutes: Int
    let price: Double
    let isActive: Bool
    let createdAt: Date?
    let updatedAt: Date?
}

struct BusinessHour: Identifiable, Codable, Hashable {
    let id: String
    let businessId: String
    let dayOfWeek: Int
    let openTime: String
    let closeTime: String
    let isAvailable: Bool
    let createdAt: Date?
    let updatedAt: Date?

    var dayTitle: String {
        switch dayOfWeek {
        case 0:
            return "Domingo"
        case 1:
            return "Lunes"
        case 2:
            return "Martes"
        case 3:
            return "Miercoles"
        case 4:
            return "Jueves"
        case 5:
            return "Viernes"
        case 6:
            return "Sabado"
        default:
            return "Dia"
        }
    }

    var scheduleText: String {
        guard isAvailable else { return "Sin servicio" }
        return "\(openTime) - \(closeTime)"
    }
}

struct AppointmentModel: Identifiable, Codable, Hashable {
    let id: String
    let customerId: String
    let businessId: String
    let serviceId: String
    let businessName: String
    let serviceName: String
    let customerName: String?
    let appointmentDate: Date
    let dateText: String
    let timeText: String
    let status: AppointmentStatus
    let createdAt: Date?
    let updatedAt: Date?

    var isPast: Bool {
        appointmentDate < Date()
    }
}
