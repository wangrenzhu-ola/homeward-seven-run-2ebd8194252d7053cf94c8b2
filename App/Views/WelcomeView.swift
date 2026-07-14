import SwiftUI

struct WelcomeView: View {
    @ObservedObject var store: AppStore
    @State private var label = ""
    @State private var understandsBoundary = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    WelcomeMasthead()
                    BoundaryCard()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Name this return home").font(.headline)
                        TextField("For example, Dad’s July discharge", text: $label)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .accessibilityLabel("Return-home plan name")
                    }
                    Toggle("I understand this app organizes packet instructions; it does not diagnose, monitor emergencies, or choose between conflicting medicine directions.", isOn: $understandsBoundary)
                        .toggleStyle(SwitchToggleStyle(tint: Theme.sage))
                    Button(action: start) {
                        Text("Start the seven-day plan")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .foregroundColor(.white)
                    .background(understandsBoundary ? Theme.accent : Color.gray)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .disabled(!understandsBoundary)
                }
                .padding(24)
            }
            .paperBackground()
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func start() {
        store.startPlan(label: label)
    }
}

private struct WelcomeMasthead: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("HOMEWARD / 7").font(.caption).fontWeight(.bold).tracking(2).foregroundColor(Theme.accent)
            Text("Bring the first week home into view.")
                .font(.system(size: 38, weight: .bold, design: .serif))
                .fixedSize(horizontal: false, vertical: true)
            Text("Turn one discharge packet into a source-linked board your family can verify together.")
                .font(.title3).foregroundColor(Theme.secondaryInk)
        }
    }
}

private struct BoundaryCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Your packet stays local by default", systemImage: "lock.shield")
                .font(.headline).foregroundColor(Theme.sage)
            Text("You choose every page, every confirmed item, and every shared line. Cloud analysis is optional and requires separate consent.")
            Divider()
            Label("For urgent symptoms, use the emergency instructions printed in the packet or contact local emergency services.", systemImage: "exclamationmark.triangle")
                .font(.subheadline).foregroundColor(Theme.secondaryInk)
        }
        .paperCard()
    }
}
