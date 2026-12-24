//
//  SettingsGeneralHelperView.swift
//  Mist
//
//  Created by Nindi Gill on 21/6/2022.
//

import Authorized
import Blessed
import EmbeddedPropertyList
import SwiftUI

struct SettingsGeneralHelperView: View {
    @State private var availableInfoPropertyList: HelperToolInfoPropertyList?
    @State private var installedInfoPropertyList: HelperToolInfoPropertyList?
    @State private var installed: Bool = false
    @State private var disabled: Bool = false
    @State private var processing: Bool = false
    @State private var showAlert: Bool = false
    @State private var error: Error?
    private let length: CGFloat = 16
    private var status: String {
        guard
            installed,
            let installed: HelperToolInfoPropertyList = installedInfoPropertyList else {
            return L10n.string("Not Installed")
        }

        let version: BundleVersion = installed.version
        return L10n.string("Installed (%@)", "\(version.major).\(version.minor).\(version.patch)")
    }

    private var disabledHint: String {
        L10n.string("launchd has marked the Privileged Helper Tool as disabled. Run the following command in Terminal, then quit and relaunch Mist:\n\nsudo launchctl enable system/%@", String.helperIdentifier)
    }

    private var errorMessage: String {
        let message: String

        if let error: BlessError = error as? BlessError {
            message = error.description
        } else {
            message = error?.localizedDescription ?? ""
        }

        return disabled ? L10n.string("%@\n\n%@", message, disabledHint) : message
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text(L10n.string("Privileged Helper Tool: %@", status))
                ScaledSystemImage(systemName: installed ? "checkmark.seal.fill" : "xmark.seal.fill", length: length)
                    .foregroundColor(installed ? .green : .red)
                Spacer()
                if processing {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .controlSize(.small)
                        .padding(.trailing)
                }
                Button(L10n.string("Install...")) {
                    install()
                }
                .disabled(installed || processing)
            }
            FooterText(L10n.string("The Mist Privileged Helper Tool is required to perform Administrator tasks when downloading macOS Firmwares and creating macOS Installers."))
            if disabled {
                Text(disabledHint)
                    .font(.caption)
                    .foregroundColor(.orange)
                    .textSelection(.enabled)
            }
        }
        .onAppear {
            verifyInstallationStatus()
        }
        .alert(isPresented: $showAlert) {
            Alert(
                title: Text(L10n.string("An error has occured!")),
                message: Text(errorMessage),
                dismissButton: .default(Text(L10n.string("OK")))
            )
        }
    }

    private func install() {
        processing = true

        do {
            try PrivilegedHelperManager.shared.authorizeAndBless()
            verifyInstallationStatus()
            processing = false
        } catch {
            verifyInstallationStatus()
            processing = false
            self.error = error

            if
                let error: AuthorizationError = error as? AuthorizationError,
                error == .canceled {
                return
            }

            showAlert = true
        }
    }

    private func verifyInstallationStatus() {
        availableInfoPropertyList = try? HelperToolInfoPropertyList(from: PrivilegedHelperTool.availableURL)
        installedInfoPropertyList = try? HelperToolInfoPropertyList(from: PrivilegedHelperTool.installedURL)
        installed = PrivilegedHelperTool.isInstalled()
        disabled = !installed && PrivilegedHelperTool.isDisabled()
    }
}

struct SettingsGeneralHelperView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsGeneralHelperView()
    }
}
