//
//  QRScannerView.swift
//  Nesto
//

import AVFoundation
import SwiftUI
import UIKit

/// Kameradan QR kodu okuyan görünüm (cihaz özelliği: kamera).
///
/// Okunan her kod `onScan` ile bildirilir; tekrarları ayıklamak view model'in işidir.
struct QRScannerView: UIViewRepresentable {

    let onScan: (String) -> Void

    // MARK: - UIViewRepresentable

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        context.coordinator.configure(view)
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        context.coordinator.onScan = onScan
    }

    static func dismantleUIView(_ uiView: PreviewView, coordinator: Coordinator) {
        coordinator.stop()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onScan: onScan)
    }

    // MARK: - PreviewView

    /// Kamera görüntüsünü kendi boyutunda tutan katman.
    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer {
            // swiftlint:disable:next force_cast
            layer as! AVCaptureVideoPreviewLayer
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {

        var onScan: (String) -> Void
        private let session = AVCaptureSession()
        /// Oturumu başlatmak ana iş parçacığını bekletir; ayrı kuyrukta yapılır.
        private let sessionQueue = DispatchQueue(label: "nesto.qr.session")

        init(onScan: @escaping (String) -> Void) {
            self.onScan = onScan
        }

        func configure(_ view: PreviewView) {
            view.previewLayer.session = session
            view.previewLayer.videoGravity = .resizeAspectFill

            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else { return }
            session.addInput(input)

            let output = AVCaptureMetadataOutput()
            guard session.canAddOutput(output) else { return }
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]

            let session = session
            sessionQueue.async { session.startRunning() }
        }

        func stop() {
            let session = session
            sessionQueue.async { session.stopRunning() }
        }

        // MARK: - AVCaptureMetadataOutputObjectsDelegate

        /// Delegate kuyruğu `.main` olduğu için burada ana aktöre geçmek güvenlidir.
        nonisolated func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            guard let code = metadataObjects.compactMap({ ($0 as? AVMetadataMachineReadableCodeObject)?.stringValue }).first else { return }
            MainActor.assumeIsolated {
                onScan(code)
            }
        }
    }
}
