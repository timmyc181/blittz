import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

struct PaletteColor: Sendable {
    let red: Double
    let green: Double
    let blue: Double
    let weight: Double

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue)
    }
}

actor PaletteExtractor {
    static let shared = PaletteExtractor()

    // Reuse the context across extractions.
    private let context = CIContext()

    func extract(from data: Data, count: Int = 5) -> [PaletteColor] {
        guard let image = CIImage(
            data: data,
            options: [.applyOrientationProperty: true]
        ) else {
            return []
        }

        // A thumbnail is sufficient for a UI palette.
        let longestSide = max(image.extent.width, image.extent.height)
        guard longestSide.isFinite, longestSide > 0 else { return [] }

        let scale = min(1, 150 / longestSide)
        let thumbnail = image.transformed(
            by: CGAffineTransform(scaleX: scale, y: scale)
        )

        let filter = CIFilter.kMeans()
        filter.inputImage = thumbnail
        filter.extent = thumbnail.extent
        filter.count = min(max(count, 1), 128)
        filter.passes = 5

        guard let output = filter.outputImage else { return [] }

        // Alpha contains cluster weights, not display opacity.
        let opaquePalette = output.settingAlphaOne(in: output.extent)
        let width = filter.count
        var pixels = [UInt8](repeating: 0, count: width * 4)
        var weightedPixels = [Float](repeating: 0, count: width * 4)
        
        weightedPixels.withUnsafeMutableBytes { buffer in
            context.render(
                output,
                toBitmap: buffer.baseAddress!,
                rowBytes: width * 4 * MemoryLayout<Float>.size,
                bounds: output.extent,
                format: .RGBAf,
                colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!
            )
        }

        pixels.withUnsafeMutableBytes { buffer in
            context.render(
                opaquePalette,
                toBitmap: buffer.baseAddress!,
                rowBytes: width * 4,
                bounds: output.extent,
                format: .RGBA8,
                colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!
            )
        }

        return (0..<width).map { index in
            let offset = index * 4
            return PaletteColor(
                red: Double(pixels[offset]) / 255,
                green: Double(pixels[offset + 1]) / 255,
                blue: Double(pixels[offset + 2]) / 255,
                weight: Double(weightedPixels[offset + 3])
            )
        }
        .sorted { $0.weight > $1.weight }
    }
    
    func dominant(from imageName: String, count: Int = 5) async -> PaletteColor? {
        let data = await MainActor.run {
            UIImage(named: imageName)?.pngData()
        }
        guard let data, !Task.isCancelled else { return nil }

        return extract(from: data, count: count).first
    }
}

extension View {
    func dominantColor(
        _ color: Binding<Color?>,
        colorScheme: Binding<ColorScheme?>,
        from imageName: String
    ) -> some View {
        task(id: imageName) { @MainActor in
            guard let dominant = await PaletteExtractor.shared.dominant(from: imageName),
                  !Task.isCancelled else { return }

            color.wrappedValue = dominant.color
            colorScheme.wrappedValue = dominant.preferredColorScheme
        }
    }
}


extension PaletteColor {
    private var luminance: Double {
        func linearize(_ component: Double) -> Double {
            component <= 0.04045
                ? component / 12.92
                : pow((component + 0.055) / 1.055, 2.4)
        }

        return 0.2126 * linearize(red)
             + 0.7152 * linearize(green)
             + 0.0722 * linearize(blue)
    }
    
    var preferredColorScheme: ColorScheme {
        let blackContrast = (luminance + 0.05) / 0.05
        let whiteContrast = 1.05 / (luminance + 0.05)

        return blackContrast >= whiteContrast ? .light : .dark
    }

    func background(
        for scheme: ColorScheme,
        minimumContrast: Double = 7
    ) -> Color {
        let isDark = scheme == .dark
        let target = min(max(minimumContrast, 1), 21)
        let destination: Double = isDark ? 0 : 1

        func blended(by amount: Double) -> PaletteColor {
            PaletteColor(
                red: red + (destination - red) * amount,
                green: green + (destination - green) * amount,
                blue: blue + (destination - blue) * amount,
                weight: weight
            )
        }

        func contrast(of candidate: PaletteColor) -> Double {
            let luminance = candidate.luminance

            return isDark
                ? 1.05 / (luminance + 0.05) // White text
                : (luminance + 0.05) / 0.05 // Black text
        }

        guard contrast(of: self) < target else {
            return color
        }

        // Find the smallest adjustment that meets the target.
        var lower = 0.0
        var upper = 1.0

        for _ in 0..<24 {
            let midpoint = (lower + upper) / 2

            if contrast(of: blended(by: midpoint)) >= target {
                upper = midpoint
            } else {
                lower = midpoint
            }
        }

        return blended(by: upper).color
    }
}
