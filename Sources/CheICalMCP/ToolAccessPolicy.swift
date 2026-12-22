import Foundation

/// Enforced at dispatch as well as tool discovery, including CLI calls.
enum ToolAccessPolicy: Equatable {
    case readOnly
    case reminderCreate
    case readWrite

    static let readOnlyNames: Set<String> = [
        "list_calendars", "list_events", "list_events_quick", "search_events",
        "check_conflicts", "find_duplicate_events", "list_reminders",
        "search_reminders", "list_reminder_tags"
    ]

    static func fromEnvironment(_ environment: [String: String] = ProcessInfo.processInfo.environment) -> Self {
        switch environment["CHE_ICAL_MCP_MODE"] {
        case "reminder-create": return .reminderCreate
        case "read-write": return .readWrite
        default: return .readOnly
        }
    }

    func allows(_ name: String) -> Bool {
        switch self {
        case .readOnly: return Self.readOnlyNames.contains(name)
        case .reminderCreate: return Self.readOnlyNames.contains(name) || name == "create_reminder"
        case .readWrite: return true
        }
    }

    var unavailableMessage: String {
        switch self {
        case .readOnly: return "tool unavailable in read-only mode"
        case .reminderCreate: return "tool unavailable in reminder-create mode"
        case .readWrite: return "tool unavailable"
        }
    }
}
