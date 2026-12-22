import XCTest
import MCP
@testable import CheICalMCP

final class ToolAccessPolicyTests: XCTestCase {
    func testReadOnlyIsDefaultAndCannotBeEnabledBySimilarValues() {
        XCTAssertEqual(ToolAccessPolicy.fromEnvironment([:]), .readOnly)
        XCTAssertEqual(ToolAccessPolicy.fromEnvironment(["CHE_ICAL_MCP_MODE": "READ-WRITE"]), .readOnly)
        XCTAssertEqual(ToolAccessPolicy.fromEnvironment(["CHE_ICAL_MCP_MODE": "read-write "]), .readOnly)
        XCTAssertEqual(ToolAccessPolicy.fromEnvironment(["CHE_ICAL_MCP_MODE": "REMINDER-CREATE"]), .readOnly)
        XCTAssertEqual(ToolAccessPolicy.fromEnvironment(["CHE_ICAL_MCP_MODE": "reminder-create "]), .readOnly)
    }

    func testEveryExposedReadOnlyToolIsAnnotatedReadOnly() {
        let tools = CheICalMCPServer.defineTools()
        let declaredNames = Set(tools.map(\.name))
        XCTAssertTrue(ToolAccessPolicy.readOnlyNames.isSubset(of: declaredNames))
        for tool in tools where ToolAccessPolicy.readOnlyNames.contains(tool.name) {
            XCTAssertEqual(tool.annotations.readOnlyHint, true, tool.name)
        }
    }

    func testOnlyReadToolsCarryReadOnlyAnnotation() {
        let tools = CheICalMCPServer.defineTools()
        let annotatedReads = Set(tools.filter { $0.annotations.readOnlyHint == true }.map(\.name))
        XCTAssertEqual(annotatedReads, ToolAccessPolicy.readOnlyNames.union(["undo_history"]))
        for tool in tools where !annotatedReads.contains(tool.name) {
            XCTAssertEqual(tool.annotations.readOnlyHint, false, tool.name)
        }
    }

    func testWriteToolsRequireExplicitOptIn() {
        let readOnly = ToolAccessPolicy.fromEnvironment([:])
        let reminderCreate = ToolAccessPolicy.fromEnvironment(["CHE_ICAL_MCP_MODE": "reminder-create"])
        let readWrite = ToolAccessPolicy.fromEnvironment(["CHE_ICAL_MCP_MODE": "read-write"])
        XCTAssertFalse(readOnly.allows("create_reminder"))
        XCTAssertTrue(reminderCreate.allows("create_reminder"))
        XCTAssertTrue(readWrite.allows("create_reminder"))
        for name in ["create_event", "update_event", "delete_calendar", "update_reminder", "delete_reminder", "create_reminders_batch", "cleanup_completed_reminders", "undo"] {
            XCTAssertFalse(readOnly.allows(name), name)
            XCTAssertFalse(reminderCreate.allows(name), name)
            XCTAssertTrue(readWrite.allows(name), name)
        }
    }

    func testReminderCreateExposesOnlyReadToolsAndSingleReminderCreation() {
        let declared = CheICalMCPServer.defineTools()
        let exposed = Set(declared.map(\.name).filter(ToolAccessPolicy.reminderCreate.allows))
        XCTAssertEqual(exposed, ToolAccessPolicy.readOnlyNames.union(["create_reminder"]))
        XCTAssertEqual(declared.first { $0.name == "create_reminder" }?.annotations.readOnlyHint, false)
    }

    func testReadOnlyDispatchRejectsAWriteBeforeArgumentParsing() async throws {
        let server = try await CheICalMCPServer(accessPolicy: .readOnly)
        do {
            _ = try await server.executeToolCall(name: "delete_calendar", arguments: [:])
            XCTFail("write tool was accepted")
        } catch ToolError.invalidParameter(let message) {
            XCTAssertEqual(message, "tool unavailable in read-only mode")
        }
    }

    func testReminderCreateDispatchRejectsOtherWritesBeforeArgumentParsing() async throws {
        let server = try await CheICalMCPServer(accessPolicy: .reminderCreate)
        do {
            _ = try await server.executeToolCall(name: "delete_reminder", arguments: [:])
            XCTFail("delete tool was accepted")
        } catch ToolError.invalidParameter(let message) {
            XCTAssertEqual(message, "tool unavailable in reminder-create mode")
        }
    }
}
