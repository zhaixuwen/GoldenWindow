// 生成 GoldenWindow 图标：深色圆角底 + 金色黄金矩形与螺旋线。
// 用法：swift make_icon.swift <输出目录(.iconset)>

import AppKit
import CoreGraphics

let phi: CGFloat = (1.0 + 5.0.squareRoot()) / 2.0
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}

func makeIcon(pixelSize: Int) -> CGImage {
    let s = CGFloat(pixelSize)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: pixelSize, height: pixelSize,
                        bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: s / 1024.0, y: s / 1024.0)   // 统一在 1024 设计稿坐标里画

    // 圆角底板（macOS 图标留白约 9%）
    let plate = CGRect(x: 92, y: 92, width: 840, height: 840)
    let platePath = CGPath(roundedRect: plate, cornerWidth: 188, cornerHeight: 188, transform: nil)

    // 背景：深褐 → 暖黑的线性渐变 + 中心金色光晕
    ctx.saveGState()
    ctx.addPath(platePath)
    ctx.clip()
    let bg = CGGradient(colorsSpace: cs,
                        colors: [rgb(0.235, 0.165, 0.075), rgb(0.090, 0.062, 0.032), rgb(0.035, 0.026, 0.016)] as CFArray,
                        locations: [0.0, 0.55, 1.0])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 932), end: CGPoint(x: 512, y: 92), options: [])

    let glow = CGGradient(colorsSpace: cs,
                          colors: [rgb(0.96, 0.72, 0.30, 0.28), rgb(0.96, 0.72, 0.30, 0.0)] as CFArray,
                          locations: [0.0, 1.0])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0,
                           endCenter: CGPoint(x: 512, y: 512), endRadius: 560, options: [])

    // 黄金矩形 + 黄金螺旋
    let W = 560.0
    let H = W / phi
    var rx = (1024.0 - W) / 2
    var ry = (1024.0 - H) / 2
    var rw = W
    var rh = H

    // 先画矩形外框与各正方形分割线（淡金色）
    ctx.setStrokeColor(rgb(0.97, 0.80, 0.45, 0.45))
    ctx.setLineWidth(5)
    ctx.setLineJoin(.round)
    ctx.stroke(CGRect(x: rx, y: ry, width: rw, height: rh))

    // 黄金螺旋：按「左 → 上 → 右 → 下」循环切正方形，四段弧在端点处切线连续，拼成一条真正的连续螺旋。
    // 最内侧几圈的正方形已经小于线宽，继续画只会堆成一团，所以到边长 < 30 就收笔，并以圆头自然结束。
    let spiral = CGMutablePath()
    ctx.setStrokeColor(rgb(0.97, 0.80, 0.45, 0.20))
    ctx.setLineWidth(3)
    var phase = 0
    var guardCount = 0
    while min(rw, rh) > 10 && guardCount < 40 {
        guardCount += 1
        let side = min(rw, rh)
        var square: CGRect
        var center: CGPoint
        var a0: CGFloat
        var a1: CGFloat
        switch phase % 4 {
        case 0: // 左
            square = CGRect(x: rx, y: ry, width: side, height: side)
            center = CGPoint(x: rx + side, y: ry)
            a0 = .pi
            a1 = .pi / 2
            rx += side
            rw -= side
        case 1: // 上
            square = CGRect(x: rx, y: ry + rh - side, width: side, height: side)
            center = CGPoint(x: rx, y: ry + rh - side)
            a0 = .pi / 2
            a1 = 0
            rh -= side
        case 2: // 右
            square = CGRect(x: rx + rw - side, y: ry, width: side, height: side)
            center = CGPoint(x: rx + rw - side, y: ry + side)
            a0 = 0
            a1 = -.pi / 2
            rw -= side
        default: // 下
            square = CGRect(x: rx, y: ry, width: side, height: side)
            center = CGPoint(x: rx + side, y: ry + side)
            a0 = -.pi / 2
            a1 = -.pi
            ry += side
            rh -= side
        }
        phase += 1
        ctx.stroke(square)
        if side >= 30 {
            spiral.addArc(center: center, radius: side, startAngle: a0, endAngle: a1, clockwise: true)
        }
    }

    // 螺旋主线：金色渐变、统一粗细 + 圆头，保持上一版的柔和曲线
    let gold = CGGradient(colorsSpace: cs,
                          colors: [rgb(1.0, 0.90, 0.60), rgb(0.98, 0.76, 0.34), rgb(0.78, 0.52, 0.16)] as CFArray,
                          locations: [0.0, 0.5, 1.0])!
    ctx.saveGState()
    ctx.addPath(platePath)
    ctx.clip()
    ctx.addPath(spiral)
    ctx.setLineWidth(26)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    ctx.drawLinearGradient(gold, start: CGPoint(x: 232, y: 686), end: CGPoint(x: 792, y: 338), options: [])
    ctx.restoreGState()

    ctx.restoreGState()

    // 底板描边
    ctx.addPath(platePath)
    ctx.setStrokeColor(rgb(1.0, 0.85, 0.55, 0.35))
    ctx.setLineWidth(6)
    ctx.strokePath()

    return ctx.makeImage()!
}

let variants: [(String, Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
]

for (name, px) in variants {
    let img = makeIcon(pixelSize: px)
    let rep = NSBitmapImageRep(cgImage: img)
    rep.size = NSSize(width: px, height: px)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        fatalError("PNG 编码失败: \(name)")
    }
    try data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
}
print("iconset 已生成：\(outDir)")
