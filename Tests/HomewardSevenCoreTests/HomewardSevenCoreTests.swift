import XCTest
@testable import HomewardSevenCore

final class HomewardSevenCoreTests: XCTestCase {
    func testCompleteFixtureHasSevenSourceLinkedCategoriesAndNoPrematureTasks() {
        let plan = FixtureFactory.threePagePlan()

        XCTAssertEqual(plan.items.count, 7)
        XCTAssertEqual(plan.items.map(\.category), [.medicines, .medicines, .appointments, .pendingResults, .warningSigns, .contacts, .contacts])
        XCTAssertEqual(plan.items.map { $0.sources.first?.pageNumber }, [1, 1, 2, 2, 3, 3, 3])
        XCTAssertTrue(plan.items.allSatisfy { !$0.sources.isEmpty })
        XCTAssertTrue(plan.items.allSatisfy { !PlanRules.canCreateTask(from: $0) })
    }

    func testConflictPreservesBothStatementsAndCannotSchedule() {
        let plan = FixtureFactory.conflictingMedicinePlan()
        let conflict = try! XCTUnwrap(plan.items.first)

        XCTAssertEqual(conflict.reviewState, .conflict)
        XCTAssertEqual(conflict.sources.count, 2)
        XCTAssertEqual(conflict.sources.map(\.snippet), ["Take SampleMed 10 mg each morning.", "Take SampleMed 20 mg each morning."])
        XCTAssertFalse(PlanRules.canCreateTask(from: conflict))
        XCTAssertFalse(PlanRules.canCreateNotification(from: conflict))
        XCTAssertFalse(conflict.detail.lowercased().contains("recommended"))
    }

    func testUnreadableMissingDateCannotBecomeTask() {
        let item = PlanItem(category: .appointments, title: "Unreadable follow-up", detail: "Retake or enter the printed date.", reviewState: .incomplete)

        XCTAssertFalse(PlanRules.canCreateTask(from: item))
        XCTAssertNil(item.dueDate)
    }

    func testEditedConfirmedAppointmentUsesCorrectedTime() {
        let corrected = Date(timeIntervalSince1970: 1_800_000_000)
        let item = PlanItem(category: .appointments, title: "Follow-up", detail: "Corrected by caregiver", dueDate: corrected, owner: "Alex", reviewState: .confirmed, wasUserEdited: true, notificationEnabled: true)

        XCTAssertTrue(PlanRules.canCreateTask(from: item))
        XCTAssertTrue(PlanRules.canCreateNotification(from: item))
        XCTAssertEqual(item.dueDate, corrected)
        XCTAssertTrue(item.wasUserEdited)
    }

    func testCloudDeclineLeavesManualPlanEligibleForBoard() {
        var plan = ReturnHomePlan(cloudConsent: false)
        plan.items = [PlanItem(category: .homeCare, title: "Keep bandage dry", detail: "Entered from page 2", owner: "Sam", reviewState: .confirmed)]
        plan.teachBackConfirmed = true

        XCTAssertFalse(plan.cloudConsent)
        XCTAssertTrue(PlanRules.canActivateBoard(plan))
    }

    func testPersistenceRestoresOwnersEditsCompletionAndQuestions() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let repository = PlanRepository(fileURL: root.appendingPathComponent("plan.json"))
        var plan = FixtureFactory.threePagePlan(now: Date(timeIntervalSince1970: 1_700_000_000))
        plan.items[0].owner = "Jordan"
        plan.items[0].wasUserEdited = true
        plan.items[0].isComplete = true
        plan.items.append(PlanItem(category: .questions, title: "Which dose is current?", detail: "Ask the clinic", reviewState: .conflict))

        try repository.save(plan)
        let restored = try repository.load()

        XCTAssertEqual(restored, plan)
        XCTAssertEqual(restored.items[0].owner, "Jordan")
        XCTAssertTrue(restored.items[0].isComplete)
        XCTAssertEqual(restored.items.last?.category, .questions)
        try? FileManager.default.removeItem(at: root)
    }

    func testSelectiveExportExcludesUnselectedMedicineAndPageData() {
        var plan = FixtureFactory.threePagePlan()
        let appointmentIndex = plan.items.firstIndex { $0.category == .appointments }!
        plan.items[appointmentIndex].reviewState = .confirmed
        let appointment = plan.items[appointmentIndex]
        let question = PlanItem(category: .questions, title: "Ask when results arrive", detail: "Open question", reviewState: .conflict)
        plan.items.append(question)

        let export = RedactedExport.text(plan: plan, selectedIDs: [appointment.id, question.id])

        XCTAssertTrue(export.contains("Appointments"))
        XCTAssertTrue(export.contains("OPEN QUESTION"))
        XCTAssertFalse(export.contains("Medicine"))
        XCTAssertFalse(export.contains("page-1.jpg"))
    }

    func testSelectiveExportWritesOnlySelectedItemsToProtectedTextFile() throws {
        var plan = FixtureFactory.threePagePlan()
        let appointmentIndex = plan.items.firstIndex { $0.category == .appointments }!
        plan.items[appointmentIndex].reviewState = .confirmed
        let appointment = plan.items[appointmentIndex]
        let question = PlanItem(category: .questions, title: "Ask when results arrive", detail: "Open question", reviewState: .conflict)
        plan.items.append(question)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let fileURL = root.appendingPathComponent("selected-handoff.txt")

        try RedactedExport.writeTextFile(plan: plan, selectedIDs: [appointment.id, question.id], to: fileURL)
        let export = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(export.contains("[CONFIRMED] Appointments: Follow-up visit"))
        XCTAssertTrue(export.contains("[OPEN QUESTION] Questions: Ask when results arrive"))
        XCTAssertFalse(export.contains("Take medicine A"))
        XCTAssertFalse(export.contains("page-1.jpg"))
        try? FileManager.default.removeItem(at: root)
    }

    func testDeleteRemovesPlanAndPacketDirectory() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let repository = PlanRepository(fileURL: root.appendingPathComponent("plan.json"))
        try repository.save(FixtureFactory.threePagePlan())
        try Data("packet".utf8).write(to: root.appendingPathComponent("page-1.jpg"))

        try repository.deletePlanAndPacketFiles()

        XCTAssertFalse(FileManager.default.fileExists(atPath: root.path))
    }

    func testSevenDayBoundaryExcludesLaterDatedTasks() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let inside = Calendar.current.date(byAdding: .day, value: 6, to: start)!
        let outside = Calendar.current.date(byAdding: .day, value: 9, to: start)!
        let plan = ReturnHomePlan(createdAt: start, items: [
            PlanItem(category: .appointments, title: "Within window", detail: "", dueDate: inside, reviewState: .confirmed),
            PlanItem(category: .appointments, title: "Later", detail: "", dueDate: outside, reviewState: .confirmed)
        ])

        XCTAssertEqual(PlanRules.sevenDayItems(in: plan).map(\.title), ["Within window"])
    }
}
