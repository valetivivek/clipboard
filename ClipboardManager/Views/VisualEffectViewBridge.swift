import SwiftUI
import AppKit

/// Bridge between NSVisualEffectView and SwiftUI for macOS Tahoe design
struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    let state: NSVisualEffectView.State
    let cornerRadius: CGFloat
    let cornerMask: CACornerMask
    
    init(
        material: NSVisualEffectView.Material = .hudWindow,
        blendingMode: NSVisualEffectView.BlendingMode = .behindWindow,
        state: NSVisualEffectView.State = .active,
        cornerRadius: CGFloat = 12.0,
        cornerMask: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    ) {
        self.material = material
        self.blendingMode = blendingMode
        self.state = state
        self.cornerRadius = cornerRadius
        self.cornerMask = cornerMask
    }
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let effectView = NSVisualEffectView()
        effectView.material = material
        effectView.blendingMode = blendingMode
        effectView.state = state
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = cornerRadius
        effectView.layer?.maskedCorners = cornerMask
        return effectView
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
        nsView.layer?.cornerRadius = cornerRadius
        nsView.layer?.maskedCorners = cornerMask
    }
}

/// macOS Tahoe-specific visual effect materials
extension VisualEffectView {
    /// HUD-style material for overlay panels
    static func hudPanel(cornerRadius: CGFloat = 16.0) -> VisualEffectView {
        VisualEffectView(
            material: .hudWindow,
            blendingMode: .behindWindow,
            state: .active,
            cornerRadius: cornerRadius
        )
    }
    
    /// Menu material for dropdown-style panels
    static func menuPanel(cornerRadius: CGFloat = 12.0) -> VisualEffectView {
        VisualEffectView(
            material: .menu,
            blendingMode: .behindWindow,
            state: .active,
            cornerRadius: cornerRadius
        )
    }
    
    /// Sidebar material for side panels
    static func sidebarPanel(cornerRadius: CGFloat = 8.0) -> VisualEffectView {
        VisualEffectView(
            material: .sidebar,
            blendingMode: .behindWindow,
            state: .active,
            cornerRadius: cornerRadius
        )
    }
    
    /// Title bar material for header areas
    static func titleBarPanel(cornerRadius: CGFloat = 8.0) -> VisualEffectView {
        VisualEffectView(
            material: .titlebar,
            blendingMode: .behindWindow,
            state: .active,
            cornerRadius: cornerRadius
        )
    }
    
    /// Vibrant material for content areas
    static func contentPanel(cornerRadius: CGFloat = 12.0) -> VisualEffectView {
        VisualEffectView(
            material: .contentBackground,
            blendingMode: .behindWindow,
            state: .active,
            cornerRadius: cornerRadius
        )
    }
}

/// Rounded rectangle with visual effect background
struct RoundedVisualEffectView: View {
    let material: NSVisualEffectView.Material
    let cornerRadius: CGFloat
    let content: () -> AnyView
    
    init<Content: View>(
        material: NSVisualEffectView.Material = .hudWindow,
        cornerRadius: CGFloat = 16.0,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.material = material
        self.cornerRadius = cornerRadius
        self.content = { AnyView(content()) }
    }
    
    var body: some View {
        ZStack {
            VisualEffectView(
                material: material,
                cornerRadius: cornerRadius
            )
            content()
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }
}

/// Floating panel with macOS Tahoe design
struct FloatingPanel<Content: View>: View {
    let content: Content
    let cornerRadius: CGFloat
    let shadowRadius: CGFloat
    
    init(
        cornerRadius: CGFloat = 16.0,
        shadowRadius: CGFloat = 20.0,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self.cornerRadius = cornerRadius
        self.shadowRadius = shadowRadius
    }
    
    var body: some View {
        RoundedVisualEffectView(
            material: .hudWindow,
            cornerRadius: cornerRadius
        ) {
            content
        }
        .shadow(
            color: .black.opacity(0.1),
            radius: shadowRadius,
            x: 0,
            y: 8
        )
    }
}

/// Adaptive visual effect that changes based on system appearance
struct AdaptiveVisualEffect: View {
    let lightMaterial: NSVisualEffectView.Material
    let darkMaterial: NSVisualEffectView.Material
    let cornerRadius: CGFloat
    let content: () -> AnyView
    
    init<Content: View>(
        lightMaterial: NSVisualEffectView.Material = .hudWindow,
        darkMaterial: NSVisualEffectView.Material = .hudWindow,
        cornerRadius: CGFloat = 16.0,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.lightMaterial = lightMaterial
        self.darkMaterial = darkMaterial
        self.cornerRadius = cornerRadius
        self.content = { AnyView(content()) }
    }
    
    var body: some View {
        ZStack {
            VisualEffectView(
                material: lightMaterial,
                cornerRadius: cornerRadius
            )
            .preferredColorScheme(.light)
            
            VisualEffectView(
                material: darkMaterial,
                cornerRadius: cornerRadius
            )
            .preferredColorScheme(.dark)
            
            content()
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }
}

/// macOS Tahoe-specific design tokens
struct TahoeDesignTokens {
    static let cornerRadius: CGFloat = 16.0
    static let smallCornerRadius: CGFloat = 8.0
    static let largeCornerRadius: CGFloat = 24.0
    
    static let shadowRadius: CGFloat = 20.0
    static let shadowOpacity: Double = 0.1
    
    static let animationDuration: Double = 0.2
    static let springAnimation = Animation.spring(response: 0.3, dampingFraction: 0.8)
    
    static let spacing: CGFloat = 12.0
    static let smallSpacing: CGFloat = 8.0
    static let largeSpacing: CGFloat = 16.0
    
    static let panelWidth: CGFloat = 400.0
    static let panelMaxHeight: CGFloat = 600.0
    static let itemHeight: CGFloat = 60.0
}

/// Preview helper for SwiftUI previews
struct VisualEffectPreview: View {
    var body: some View {
        VStack(spacing: 20) {
            FloatingPanel {
                VStack {
                    Text("HUD Panel")
                        .font(.headline)
                    Text("macOS Tahoe Design")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }
            
            RoundedVisualEffectView(material: .menu) {
                VStack {
                    Text("Menu Panel")
                        .font(.headline)
                    Text("Rounded corners")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }
        }
        .padding()
        .frame(width: 300, height: 200)
    }
}

#Preview {
    VisualEffectPreview()
}
