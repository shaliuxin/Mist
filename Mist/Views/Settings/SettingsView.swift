//
//  SettingsView.swift
//  Mist
//
//  Created by Nindi Gill on 15/6/2022.
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var sparkleUpdater: SparkleUpdater
    private let width: CGFloat = 540

    var body: some View {
        TabView {
            SettingsGeneralView(sparkleUpdater: sparkleUpdater)
                .tabItem { Label(L10n.string("General"), systemImage: "gear") }
            SettingsFirmwaresView()
                .tabItem { Label(L10n.string("Firmwares"), systemImage: "memorychip") }
            SettingsInstallersView()
                .tabItem { Label(L10n.string("Installers"), systemImage: "desktopcomputer.and.arrow.down") }
            SettingsApplicationsView()
                .tabItem { Label(L10n.string("Applications"), systemImage: "macwindow") }
            SettingsDiskImagesView()
                .tabItem { Label(L10n.string("Disk Images"), systemImage: "opticaldiscdrive") }
            SettingsISOsView()
                .tabItem { Label(L10n.string("ISOs"), systemImage: "opticaldisc") }
            SettingsPackagesView()
                .tabItem { Label(L10n.string("Packages"), systemImage: "shippingbox") }
            SettingsAboutView()
                .tabItem { Label(L10n.string("About"), systemImage: "info.circle") }
        }
        .frame(width: width)
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView(sparkleUpdater: SparkleUpdater())
    }
}
