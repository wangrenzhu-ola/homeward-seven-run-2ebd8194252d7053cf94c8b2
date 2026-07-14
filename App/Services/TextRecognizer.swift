import Foundation
import ImageIO
import Vision

final class TextRecognizer {
    func recognize(url: URL, quarterTurns: Int, completion: @escaping (Result<String, Error>) -> Void) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            completion(.success("")); return
        }
        let request = VNRecognizeTextRequest { request, error in
            if let error { completion(.failure(error)); return }
            let text = (request.results as? [VNRecognizedTextObservation])?
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n") ?? ""
            completion(.success(text))
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        let orientations: [CGImagePropertyOrientation] = [.up, .right, .down, .left]
        let handler = VNImageRequestHandler(cgImage: image, orientation: orientations[quarterTurns % 4])
        DispatchQueue.global(qos: .userInitiated).async {
            do { try handler.perform([request]) } catch { completion(.failure(error)) }
        }
    }
}
