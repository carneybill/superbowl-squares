import MessageUI
import SwiftUI

struct TextMessageComposerView: UIViewControllerRepresentable {
    let recipients: [String]
    let messageBody: String

    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let composer = MFMessageComposeViewController()
        composer.messageComposeDelegate = context.coordinator
        composer.recipients = recipients
        composer.body = messageBody
        return composer
    }

    func updateUIViewController(_ uiViewController: MFMessageComposeViewController, context: Context) {}

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        private let dismiss: DismissAction

        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }

        func messageComposeViewController(
            _ controller: MFMessageComposeViewController,
            didFinishWith result: MessageComposeResult
        ) {
            dismiss()
        }
    }
}

struct TextMessageButton<Label: View>: View {
    let recipients: [String]
    let messageBody: String
    @ViewBuilder let label: () -> Label

    @State private var showingComposer = false

    var body: some View {
        if MFMessageComposeViewController.canSendText() {
            Button {
                showingComposer = true
            } label: {
                label()
            }
            .sheet(isPresented: $showingComposer) {
                TextMessageComposerView(recipients: recipients, messageBody: messageBody)
            }
        } else {
            ShareLink(item: messageBody) {
                label()
            }
        }
    }
}
