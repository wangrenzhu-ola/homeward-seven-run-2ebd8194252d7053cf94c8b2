import Foundation

public enum FixtureFactory {
    public static func threePagePlan(now: Date = Date()) -> ReturnHomePlan {
        let page1 = PacketPage(order: 1, imageFilename: "page-1.jpg", recognizedText: "Take medicine A 10 mg daily. Stop medicine B.", quality: .ready)
        let page2 = PacketPage(order: 2, imageFilename: "page-2.jpg", recognizedText: "Follow up Tuesday at 9 AM. Call Cardiology for pending result.", quality: .ready)
        let page3 = PacketPage(order: 3, imageFilename: "page-3.jpg", recognizedText: "Call 555-0100 for fever. Cardiology: 555-0110. Home health: 555-0120.", quality: .ready)
        let pages = [page1, page2, page3]
        let categories: [InstructionCategory] = [.medicines, .medicines, .appointments, .pendingResults, .warningSigns, .contacts, .contacts]
        let titles = ["Take medicine A", "Stop medicine B", "Follow-up visit", "Ask about test result", "Printed warning instruction", "Cardiology contact", "Home health contact"]
        let sourcePages = [page1, page1, page2, page2, page3, page3, page3]
        let items = zip(categories, titles).enumerated().map { offset, value in
            let page = sourcePages[offset]
            return PlanItem(category: value.0, title: value.1, detail: page.recognizedText, dueDate: offset == 2 ? now : nil, reviewState: .draft, sources: [SourceStatement(pageID: page.id, pageNumber: page.order, snippet: page.recognizedText)])
        }
        return ReturnHomePlan(createdAt: now, pages: pages, items: items)
    }

    public static func conflictingMedicinePlan() -> ReturnHomePlan {
        let page1 = PacketPage(order: 1, imageFilename: "page-1.jpg", recognizedText: "Take SampleMed 10 mg each morning.", quality: .ready)
        let page2 = PacketPage(order: 2, imageFilename: "page-2.jpg", recognizedText: "Take SampleMed 20 mg each morning.", quality: .ready)
        let item = PlanItem(category: .medicines, title: "Clarify SampleMed dose", detail: "Two packet pages disagree. Contact the listed care team.", reviewState: .conflict, sources: [SourceStatement(pageID: page1.id, pageNumber: 1, snippet: page1.recognizedText), SourceStatement(pageID: page2.id, pageNumber: 2, snippet: page2.recognizedText)])
        return ReturnHomePlan(pages: [page1, page2], items: [item])
    }
}
