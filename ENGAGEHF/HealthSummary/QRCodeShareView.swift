//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import CoreImage.CIFilterBuiltins
import GroveViews
import SwiftUI


private struct ScanBrightness: UIViewRepresentable {
    final class ScreenView: UIView {
        private weak var adjustedScreen: UIScreen?
        private var originalBrightness: CGFloat = 0
        var isActive = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateBrightness()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            updateBrightness()
        }

        func updateBrightness() {
            let screen = isActive ? window?.windowScene?.screen : nil
            guard adjustedScreen !== screen else {
                return
            }
            adjustedScreen?.brightness = originalBrightness
            adjustedScreen = screen
            if let screen {
                originalBrightness = screen.brightness
                screen.brightness = 1
            }
        }
    }

    let isActive: Bool

    static func dismantleUIView(_ view: ScreenView, coordinator: ()) {
        view.isActive = false
        view.updateBrightness()
    }

    func makeUIView(context: Context) -> ScreenView {
        ScreenView()
    }

    func updateUIView(_ view: ScreenView, context: Context) {
        view.isActive = isActive
        view.updateBrightness()
    }
}


struct QRCodeShareView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var qrCodeImage: UIImage?
    
    let url: String
    let code: String
    let timeRemaining: Int
    
    
    var body: some View {
        VStack {
            GroupBox(label: Text("Health Summary QR Code")) {
                VStack(alignment: .leading) {
                    Text("This QR code can be scanned by your healthcare provider to share your health summary.")
                    VStack {
                        Text("Expires in: \(Int(timeRemaining) / 60):\(String(format: "%02d", Int(timeRemaining) % 60))")
                            .foregroundStyle(.secondary)
                        if let image = qrCodeImage {
                            Image(uiImage: image)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .accessibilityLabel("QR code for sharing your health summary with your doctor")
                        } else {
                            qrCodePlaceholderView
                        }
                    }
                        .padding(.top)
                    GroupBox {
                        HStack {
                            Text("One-time Code")
                                .bold()
                            Spacer()
                            Text(code.uppercased())
                                .font(.body.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }
                .padding()
            Spacer()
        }
            .task(id: url) {
                qrCodeImage = generateQRCode(from: url)
            }
            .background {
                ScanBrightness(isActive: scenePhase == .active && qrCodeImage != nil)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
    
    
    private var qrCodePlaceholderView: some View {
        RoundedRectangle(cornerRadius: 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .foregroundColor(.white)
            .overlay(
                ProgressView()
                    .scaleEffect(1.5)
            )
    }
    
    private func generateQRCode(from string: String) -> UIImage {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        filter.message = Data(string.utf8)

        if let outputImage = filter.outputImage {
            if let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
                return UIImage(cgImage: cgImage)
            }
        }

        return UIImage(systemName: "xmark.circle") ?? UIImage()
    }
}

#Preview {
    QRCodeShareView(url: "/example-link", code: "1111", timeRemaining: 10)
}
