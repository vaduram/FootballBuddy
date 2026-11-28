import AppCore
import SwiftUI

struct WatchHomeView: View {
    let capabilities: DeviceCapabilities

    var body: some View {
        NavigationStack {
            List {
                Button {} label: {
                    Label("Start", systemImage: "figure.soccer")
                }
                .disabled(true)

                Section("On this watch") {
                    ForEach(capabilities.features, id: \.self) { feature in
                        Text(feature.title)
                    }
                }
            }
            .navigationTitle("Football Buddy")
        }
    }
}
