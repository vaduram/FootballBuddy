import AppCore
import UIKit

/// A drawn footballer standing in for a cut-out photo in demo screenshots; the demo has no photo of a
/// real person.
enum DemoPlayerPhoto {
    static func make() -> PlayerPhoto? {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: CGSize(width: 240, height: 780), format: format).image { context in
            context.cgContext.translateBy(x: -60, y: -18)
            let skin = UIColor(red: 0.78, green: 0.56, blue: 0.42, alpha: 1)
            let hair = UIColor(red: 0.16, green: 0.11, blue: 0.08, alpha: 1)
            let shirt = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
            let shorts = UIColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1)
            func fill(_ color: UIColor, _ points: [CGPoint]) {
                let path = UIBezierPath()
                path.move(to: points[0])
                for point in points.dropFirst() { path.addLine(to: point) }
                path.close()
                color.setFill()
                path.fill()
            }
            func oval(_ color: UIColor, _ rect: CGRect) {
                color.setFill()
                UIBezierPath(ovalIn: rect).fill()
            }
            // Arms, then the shirt over their tops.
            fill(skin, [CGPoint(x: 96, y: 200), CGPoint(x: 124, y: 210), CGPoint(x: 106, y: 470), CGPoint(x: 74, y: 466)])
            fill(skin, [CGPoint(x: 264, y: 200), CGPoint(x: 236, y: 210), CGPoint(x: 254, y: 470), CGPoint(x: 286, y: 466)])
            oval(skin, CGRect(x: 71, y: 460, width: 36, height: 40))
            oval(skin, CGRect(x: 253, y: 460, width: 36, height: 40))
            fill(skin, [CGPoint(x: 160, y: 136), CGPoint(x: 200, y: 136), CGPoint(x: 204, y: 212), CGPoint(x: 156, y: 212)])
            // Legs, socks with a white band, boots.
            fill(skin, [CGPoint(x: 112, y: 550), CGPoint(x: 172, y: 556), CGPoint(x: 166, y: 680), CGPoint(x: 124, y: 680)])
            fill(skin, [CGPoint(x: 188, y: 556), CGPoint(x: 248, y: 550), CGPoint(x: 236, y: 680), CGPoint(x: 194, y: 680)])
            fill(shirt, [CGPoint(x: 122, y: 660), CGPoint(x: 167, y: 660), CGPoint(x: 164, y: 764), CGPoint(x: 125, y: 764)])
            fill(shirt, [CGPoint(x: 193, y: 660), CGPoint(x: 238, y: 660), CGPoint(x: 235, y: 764), CGPoint(x: 196, y: 764)])
            fill(.white, [CGPoint(x: 122, y: 672), CGPoint(x: 167, y: 672), CGPoint(x: 166, y: 684), CGPoint(x: 123, y: 684)])
            fill(.white, [CGPoint(x: 193, y: 672), CGPoint(x: 238, y: 672), CGPoint(x: 237, y: 684), CGPoint(x: 194, y: 684)])
            UIColor.black.setFill()
            UIBezierPath(roundedRect: CGRect(x: 98, y: 754, width: 72, height: 36), cornerRadius: 16).fill()
            UIBezierPath(roundedRect: CGRect(x: 190, y: 754, width: 72, height: 36), cornerRadius: 16).fill()
            fill(shorts, [CGPoint(x: 114, y: 416), CGPoint(x: 246, y: 416), CGPoint(x: 264, y: 562), CGPoint(x: 186, y: 568),
                          CGPoint(x: 180, y: 520), CGPoint(x: 174, y: 568), CGPoint(x: 96, y: 562)])
            fill(shirt, [CGPoint(x: 150, y: 170), CGPoint(x: 100, y: 186), CGPoint(x: 68, y: 282), CGPoint(x: 110, y: 296),
                         CGPoint(x: 120, y: 246), CGPoint(x: 116, y: 436), CGPoint(x: 244, y: 436), CGPoint(x: 240, y: 246),
                         CGPoint(x: 250, y: 296), CGPoint(x: 292, y: 282), CGPoint(x: 260, y: 186), CGPoint(x: 210, y: 170),
                         CGPoint(x: 180, y: 206)])
            let number = NSAttributedString(string: "8", attributes: [
                .font: UIFont.systemFont(ofSize: 120, weight: .heavy),
                .foregroundColor: UIColor.white,
            ])
            let size = number.size()
            number.draw(at: CGPoint(x: 180 - size.width / 2, y: 330 - size.height / 2))
            // Head: hair behind the face, ears at its sides.
            oval(hair, CGRect(x: 124, y: 26, width: 112, height: 70))
            oval(skin, CGRect(x: 120, y: 86, width: 18, height: 30))
            oval(skin, CGRect(x: 222, y: 86, width: 18, height: 30))
            oval(skin, CGRect(x: 130, y: 44, width: 100, height: 112))
            oval(hair, CGRect(x: 132, y: 32, width: 96, height: 34))
        }
        return image.pngData().map { PlayerPhoto(image: $0, isCutout: true) }
    }
}
