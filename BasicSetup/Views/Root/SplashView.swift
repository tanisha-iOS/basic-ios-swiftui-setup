import SwiftUI
import UIKit

// Pure presentation — RootView triggers the restore and switches away once status leaves .checking.
struct SplashView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "app.fill")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("BasicSetup")
                .font(.title.bold())
            ProgressView()
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

#Preview {
    SplashView()
}
