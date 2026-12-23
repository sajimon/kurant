import Foundation
import CoreGraphics

enum Lighthouse {
    static func render(night: Bool, pixels: Int, phase: Double = 0) -> CGImage {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                        bytesPerRow: pixels * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x: 0, y: Double(pixels))
        c.scaleBy(x: Double(pixels)/256, y: -Double(pixels)/256)
        let small = pixels <= 64
        let t = phase * 2 * Double.pi
        func color(_ hex: Int, _ opacity: Double = 1) -> CGColor {
            CGColor(srgbRed: Double(hex >> 16)/255, green: Double(hex >> 8 & 255)/255,
                    blue: Double(hex & 255)/255, alpha: opacity)
        }
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        func gradient(_ colors: [Int], _ start: CGPoint, _ end: CGPoint) {
            let g = CGGradient(colorsSpace: space, colors: colors.map { color($0) } as CFArray, locations: nil)!
            c.drawLinearGradient(g, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double = 0) -> CGPath {
            CGPath(roundedRect: CGRect(x: x,y: y,width: w,height: h), cornerWidth: radius, cornerHeight: radius, transform: nil)
        }
        func poly(_ points: [CGPoint]) -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: points)
            path.closeSubpath()
            return path
        }
        func fill(_ shape: CGPath, _ hex: Int, _ alpha: Double = 1) {
            c.addPath(shape)
            c.setFillColor(color(hex, alpha))
            c.fillPath()
        }
        func shade(_ shape: CGPath, _ colors: [Int]) {
            c.saveGState()
            c.addPath(shape)
            c.clip()
            let b = shape.boundingBox
            gradient(colors, p(b.minX,0), p(b.maxX,0))
            c.restoreGState()
        }
        func glow(_ x: Double, _ y: Double, _ radius: Double, _ hue: Int, _ alpha: Double) {
            let g = CGGradient(colorsSpace: space, colors: [color(hue,alpha),color(hue,0)] as CFArray, locations: nil)!
            c.drawRadialGradient(g, startCenter: p(x,y), startRadius: 0, endCenter: p(x,y), endRadius: radius, options: [])
        }
        let ink = 0x092038
        c.addPath(rect(0,0,256,256,small ? 40 : 48))
        c.clip()
        gradient(night ? [0x070e35,0x153782,0x496ec2] : [0x069edf,0x4ee1fb,0xfff3ce], p(0,0),p(0,144))
        if night {
            for (i, xy) in [(23,58),(152,22),(219,49),(177,79),(241,98),(138,105),(34,117),(196,13),(13,95),(208,109),(157,55),(232,26)].enumerated() {
                let x = Double(xy.0), y = Double(xy.1)
                let light = 0.56 + 0.23 * cos(t + Double(i)*2.4)
                let r = (small ? 4.5 : 2.5) * (0.6 + light)
                if i < 4 {
                    glow(x,y,16,0x8befff,light*0.65)
                    fill(poly([p(x-r*1.6,y),p(x-r*0.32,y-r*0.32),p(x,y-r*2),p(x+r*0.32,y-r*0.32),
                               p(x+r*1.6,y),p(x+r*0.32,y+r*0.32),p(x,y+r*2),p(x-r*0.32,y+r*0.32)]),0xffffff,light)
                } else { fill(rect(x-r/2,y-r/2,r,r,r/2),0xc7efff,light) }
            }
        } else {
            for (x,y,w) in [(6,112,58),(154,100,47),(193,95,75),(132,121,96)] {
                fill(rect(Double(x),Double(y),Double(w),4,2),0xffffff,0.42)
            }
            func gull(_ x: Double, _ y: Double, _ width: Double, _ a: Double) {
                let path = CGMutablePath()
                path.move(to:p(x-width,y-12*a))
                path.addQuadCurve(to:p(x,y), control:p(x-width*0.35,y-12*a-5))
                path.addQuadCurve(to:p(x+width,y-12*a),control:p(x+width*0.35,y-12*a-5))
                c.addPath(path)
                c.setLineCap(.round)
                c.setStrokeColor(color(ink))
                c.setLineWidth(small ? 9 : width*0.19)
                c.strokePath()
            }
            gull(201+4*sin(t),56+4*sin(t),33,cos(t))
            gull(158-3*sin(t),86-3*sin(t),17,cos(t+1.4))
        }
        c.saveGState()
        c.clip(to: CGRect(x: 0, y: 136, width: 256, height: 120))
        gradient(night ? [0x204bae,0x102e81,0x05143f] : [0x1077b1,0x00b7d0,0x004a91],p(0,136),p(0,256))
        fill(rect(0,136,256,2),0xafffff,0.65)
        for i in 0..<(small ? 22 : 75) {
            let f = Double(i)
            let x = Double((i*71 + i*i*19) % 263) + 7*cos(t+f)
            let y = 140 + Double(i*31 % 116) + 2*sin(t+f)
            let width = 13 + 19*(1+sin(t+f*3))
            fill(rect(x-12,y,width,small ? 5 : 2+f.truncatingRemainder(dividingBy: 3),2),
                 i%3 == 0 ? ink : 0xb4ffff,0.24+0.12*cos(f+t))
        }
        if night {
            glow(215,178,81,0xff9632,0.28)
            for i in 0..<24 {
                let f = Double(i)
                let x = 239 - f*2.7 + 3*sin(t+f*2.5)
                let width = 9+f*1.8+4*cos(t+f)
                fill(rect(x-width/2,138+5*f,width,5.3,2.6),i%4 == 0 ? 0xfff3ab : 0xffc64a,0.74+0.06*cos(t+f))
            }
        }
        c.restoreGState()
        fill(rect(12,230,135,12,6),ink,0.5)
        let tower = poly([p(49,91),p(111,91),p(123,218),p(37,218)])
        shade(tower,night ? [0x14203f,0x64678a,0xffedb5] : [0x476387,0xeef8ff,0xfff8d7])
        fill(poly([p(49,93),p(64,93),p(57,218),p(37,218)]),night ? 0x851938 : 0xcc3038)
        shade(poly([p(45,139),p(115,139),p(118,163),p(42,163)]),
              [0x801535,0xec4340,0xff8653])
        fill(poly([p(48,99),p(112,99),p(114,115),p(47,118)]),ink,0.38)
        for y in [109.0,174.0] {
            fill(rect(83,y,14,23,7),ink)
            fill(rect(86,y+3,8,16,4),0xffda66)
        }
        shade(rect(19,209,122,23,5),[0x0a1934,0x324765,0x101c31])
        fill(rect(20,209,120,5,2),0xebb859)
        fill(rect(9,229,57,4,2),0xdcffff,0.8)
        fill(rect(107,233,54,4,2),0xdcffff,0.8)
        glow(80,63,82,0x28ffa3,night ? 0.54 : 0.25)
        fill(rect(37,32,86,66,4),ink)
        shade(rect(45,38,70,53),[0x008453,0x03dd78,0x47ff94,0x00aa71])
        let lens = 80 + 20*sin(t)
        glow(lens,63,33,0xe4ff91,0.92)
        fill(rect(lens-4,43,8,40,4),0xf0ffb3,0.64)
        if !small {
            for x in [54.0,103.0] { fill(rect(x,38,3,53),ink,0.45) }
            fill(rect(45,38,70,6),ink,0.28)
        }
        fill(rect(23,87,114,15,4),ink)
        shade(rect(25,87,110,6,2),[0xbe2933,0xff7654,0xffdf83])
        fill(rect(76,4,8,17,4),ink)
        let roof = CGMutablePath()
        roof.move(to:p(29,34))
        roof.addQuadCurve(to:p(80,11),control:p(55,10))
        roof.addQuadCurve(to:p(131,34),control:p(105,10))
        shade(roof,[0x18283e,0x54647c,0xc0d9e3,0x435775])
        fill(rect(25,31,110,8,4),ink)
        return c.makeImage()!
    }
}
