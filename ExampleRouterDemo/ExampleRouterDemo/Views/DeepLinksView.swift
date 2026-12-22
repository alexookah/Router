//
//  DeepLinksView.swift
//  ExampleRouterDemo
//
//  Created by Alexandros Lykesas on 15/4/26.
//

import SwiftUI

struct DeepLinksView: View {
    @Environment(\.openURL) private var openURL

    private let deepLinks: [(label: String, description: String, url: String)] = [
        ("Home", "Switches to Home tab", "routerdemo://home"),
        ("Home Detail", "Switches to Home tab, pushes Detail \"42\"", "routerdemo://home/42"),
        ("Edit Profile", "Switches to Profile tab, opens full-screen editor", "routerdemo://profile/edit"),
        ("Split Article", "Switches to Split tab, shows Article 7 as a sidebar row would", "routerdemo://split/article/7"),
        ("Split Folder", "Switches to Split tab, drills Folder 2 in the sidebar", "routerdemo://split/folder/2"),
    ]

    var body: some View {
        List {
            Section {
                Text("Tap a link below to simulate a deep link. The same handler is used for real deep links from outside the app.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Available Deep Links") {
                ForEach(deepLinks, id: \.url) { link in
                    Button {
                        guard let url = URL(string: link.url) else { return }
                        openURL(url)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(link.label)
                                .font(.headline)
                            Text(link.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(link.url)
                                .font(.caption2)
                                .monospaced()
                                .foregroundStyle(.blue)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            Section("How It Works") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("1. .onDeepLink on the TabView handles incoming URLs")
                    Text("2. The openURL environment is overridden to intercept routerdemo:// URLs")
                    Text("3. The handler selects the tab on the TabRouter and navigates with that tab's router")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Deep Links")
    }
}
