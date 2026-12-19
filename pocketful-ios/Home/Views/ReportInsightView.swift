import SwiftUI

/// The sheet where the user tells us what's wrong with an AI-written insight.
struct ReportInsightView: View {

    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: ReportInsightViewModel

    init(viewModel: ReportInsightViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.hasSent {
                    thanksMessage
                } else {
                    form
                }
            }
            .background(.appBackground)
            .navigationTitle("Report Insight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !viewModel.hasSent {
                        Button("Cancel") {
                            dismiss()
                        }
                        .disabled(viewModel.isSending)
                    }
                }
            }
            .appAlert(alert: $viewModel.activeAlert)
        }
        // Stops a swipe-down from closing the sheet halfway through sending.
        .interactiveDismissDisabled(viewModel.isSending)
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                reportedInsight

                field("What's wrong?") {
                    VStack(spacing: 10) {
                        ForEach(InsightReportReason.allCases) { reason in
                            reasonRow(reason)
                        }
                    }
                }

                field("Anything else?", hint: "Optional. This goes to the Pocketful team.") {
                    noteField
                }
            }
            .padding()
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            sendButton
                .padding()
        }
    }

    /// The reminder being reported, so the user knows which insight this is about.
    private var reportedInsight: some View {
        Text(viewModel.insight.reminder)
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.bold.font(size: 26))
    }

    /// One tappable reason; the chosen one gets a green fill and a checkmark.
    private func reasonRow(_ reason: InsightReportReason) -> some View {
        let isSelected = viewModel.reason == reason
        return Button {
            HapticManager.shared.triggerSelection()
            viewModel.reason = reason
        } label: {
            HStack {
                Text(reason.title)
                    .multilineTextAlignment(.leading)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                }
            }
            .font(.system(size: 16))
            .foregroundStyle(.textPrimary)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 20).fill(.appGreen.opacity(isSelected ? 0.15 : 0.04)))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.appGreen.opacity(isSelected ? 0.6 : 0.1), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var noteField: some View {
        VStack(alignment: .trailing, spacing: 6) {
            TextField("Tell us what felt off...", text: $viewModel.note, axis: .vertical)
                .lineLimit(4...)
                .foregroundStyle(.textPrimary)
                .font(.system(size: 17))
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 24).fill(.textOffWhite.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(.textPrimary.opacity(0.05), lineWidth: 1))

            Text("\(viewModel.note.count)/\(ReportInsightViewModel.noteCharacterLimit)")
                .foregroundStyle(.textPrimary.opacity(0.5))
                .font(.system(size: 13))
        }
    }

    private var sendButton: some View {
        Button {
            Task { await viewModel.sendReport() }
        } label: {
            if viewModel.isSending {
                ProgressView()
                    .tint(.textOffWhite)
            } else {
                Text("Send report")
            }
        }
        .buttonStyle(AppButtonStyle(
            backgroundColor: .appGreen,
            foregroundColor: .textOffWhite,
            cornerRadius: 30
        ))
        .opacity(viewModel.canSend || viewModel.isSending ? 1 : 0.5)
        .disabled(!viewModel.canSend)
    }

    private var thanksMessage: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.appGreen)
            Text("Thanks for letting us know")
                .foregroundStyle(.textPrimary)
                .font(FontManager.CormorantGaramond.bold.font(size: 28))
            Text("We'll write you a new insight in its place.")
                .foregroundStyle(.textPrimary.opacity(0.7))
                .font(.system(size: 17))
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) {
            Button("Done") {
                dismiss()
            }
            .buttonStyle(AppButtonStyle(
                backgroundColor: .appGreen,
                foregroundColor: .textOffWhite,
                cornerRadius: 30
            ))
            .padding()
        }
    }

    /// A labeled section of the form, with an optional gray hint under the label.
    private func field<Content: View>(_ label: String, hint: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .foregroundStyle(.textPrimary)
                .font(FontManager.CormorantGaramond.bold.font(size: 22))

            if let hint {
                Text(hint)
                    .foregroundStyle(.textPrimary.opacity(0.6))
                    .font(.system(size: 14))
            }

            content()
        }
    }
}

#Preview {
    ReportInsightView(viewModel: ReportInsightViewModel(
        insight: Insight(reminder: "Slow down", body: "Small pauses help.", icon: .calm),
        authService: PreviewAuthService(userID: "preview"),
        insightReportsService: PreviewInsightReportsService(),
        onReportSent: {}
    ))
}
