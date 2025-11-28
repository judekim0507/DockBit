//
//  AboutSheet.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r: UInt64
        let g: UInt64
        let b: UInt64
        r = (int >> 16) & 0xFF
        g = (int >> 8) & 0xFF
        b = int & 0xFF

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}

struct AboutSheet: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header Section
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "1E1E1E"), Color(hex: "624D31")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 16) {
                    HStack {
                        Spacer()
                        Button(action: { dismiss() }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 16)
                    .padding(.trailing, 16)

                    Spacer()

                    if let appIcon = NSImage(named: "AppIcon") {
                        Image(nsImage: appIcon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 100, height: 100)
                            .shadow(radius: 10)
                    } else {
                        Image(systemName: "rectangle.stack.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(.white)
                            .shadow(radius: 10)
                    }

                    VStack(spacing: 4) {
                        Text("DockBit")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Version 1.0.0")
                            .font(.subheadline)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.ultraThinMaterial, in: Capsule())
                            .foregroundStyle(.white)
                    }

                    Spacer()
                        .frame(height: 20)
                }
            }
            .frame(height: 280)

            // Content Section
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        Text("Manage your macOS Dock with ease")
                            .font(.title3.weight(.medium))
                            .multilineTextAlignment(.center)

                        Text(
                            "DockBit allows you to create and switch between different Dock configurations (Bits) for different workflows. Organize your workspace exactly how you need it."
                        )
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    }
                    .padding(.top, 24)

                    // Actions
                    VStack(spacing: 12) {
                        Button(action: {
                            if let url = URL(string: "https://judekim.ca") {
                                NSWorkspace.shared.open(url)
                            }
                        }) {
                            HStack {
                                Image(systemName: "link")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 20, height: 20)
                                Text("Visit my website")
                                    .font(.system(size: 16, weight: .medium, design: .rounded))
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.yellow)
                            .foregroundColor(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                        }
                        .buttonStyle(.plain)

                        Button(action: {
                            if let url = URL(string: "https://github.com/judekim0507/dockbit") {
                                NSWorkspace.shared.open(url)
                            }
                        }) {
                            HStack {
                                Image("github-mark")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 20, height: 20)
                                    .foregroundColor(.primary)
                                Text("Visit our repo")
                                    .font(.system(size: 16, weight: .medium, design: .rounded))
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.primary.opacity(0.1))
                            .foregroundColor(.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 24)

                    Divider()
                        .padding(.horizontal, 24)

                    // Footer
                    VStack(spacing: 12) {
                        Text("Made with ❤️ by Jude Kim")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .frame(width: 400, height: 650)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

#Preview {
    AboutSheet()
}
