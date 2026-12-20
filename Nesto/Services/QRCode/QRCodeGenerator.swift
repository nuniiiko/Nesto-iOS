//
//  QRCodeGenerator.swift
//  Nesto
//

import CoreImage.CIFilterBuiltins
import UIKit

/// Metni QR kod görseline çevirir (Core Image).
enum QRCodeGenerator {

    private static let context = CIContext()

    /// - Parameter scale: Her QR modülünün piksel boyutu; görsel bulanıklaşmadan büyür.
    static func image(for text: String, scale: CGFloat = 12) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: scale, y: scale)),
              let cgImage = context.createCGImage(output, from: output.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
