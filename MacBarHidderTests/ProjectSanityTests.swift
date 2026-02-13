import XCTest

final class ProjectSanityTests: XCTestCase {
    func test_manualChecklist_exists() {
        let fileManager = FileManager.default
        let relativePath = "docs/testing/manual-checklist.md"

        if fileManager.fileExists(atPath: relativePath) {
            return
        }

        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .path
        let absolutePath = projectRoot + "/" + relativePath

        XCTAssertTrue(fileManager.fileExists(atPath: absolutePath))
    }
}
