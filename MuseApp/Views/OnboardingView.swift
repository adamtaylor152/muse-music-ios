import AVFoundation
import MuseCore
import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @StateObject private var bonjour = MuseBonjourScanner()

    @State private var mode: AuthMode = .pair
    @State private var showScanner = false
    @State private var pairUriOrCode = ""
    @State private var serverUrl = ""
    @State private var username = ""
    @State private var password = ""
    @State private var busy = false
    @State private var errorText: String?

    enum AuthMode: String, CaseIterable {
        case pair = "QR / Code"
        case login = "Password"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MuseAmbientBackdrop(tint: MuseTheme.brandCyan, secondaryTint: MuseTheme.brandViolet, intensity: 0.24)

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        // Branded App Hero
                        VStack(spacing: 14) {
                            MuseLogoMark(size: 68, showTileBackground: true)
                                .shadow(color: MuseTheme.brandIndigo.opacity(0.38), radius: 24, y: 8)

                            VStack(spacing: 6) {
                                MuseBrandLockup(titleSize: 30, showIcon: false)
                                Text("Lossless local streaming, Sweet Fades, synced karaoke lyrics, and multi-room audio from your Muse 360 server.")
                                    .font(.subheadline)
                                    .foregroundStyle(MuseTheme.secondaryText)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 8)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 18)

                        // Connection Mode Switcher
                        Picker("Connection Mode", selection: $mode) {
                            ForEach(AuthMode.allCases, id: \.self) { m in
                                Text(m.rawValue).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)

                        // Primary Connection Card
                        VStack(alignment: .leading, spacing: 14) {
                            if mode == .pair {
                                Button {
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    showScanner = true
                                } label: {
                                    Label("Scan Pairing QR Code", systemImage: "qrcode.viewfinder")
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                }
                                .buttonStyle(MusePrimaryButtonStyle())

                                Text("Open Muse 360 → Music → Mobile & Pairing to display your instant QR code.")
                                    .font(.caption)
                                    .foregroundStyle(MuseTheme.secondaryText)

                                Divider().overlay(MuseTheme.hairline)

                                fieldBox("Paste musemusic://pair?... URI or code", text: $pairUriOrCode)

                                if !pairUriOrCode.lowercased().hasPrefix("musemusic://") {
                                    fieldBox("Server URL (e.g. http://192.168.1.50:4000)", text: $serverUrl, isUrl: true)
                                }

                                Button {
                                    Task { await submitPairCode() }
                                } label: {
                                    Group {
                                        if busy {
                                            ProgressView().tint(.white)
                                        } else {
                                            Text("Pair Device")
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                }
                                .buttonStyle(MuseGlassButtonStyle())
                                .disabled(busy || pairUriOrCode.trimmingCharacters(in: .whitespaces).isEmpty)
                            } else {
                                fieldBox("Server URL (e.g. http://192.168.1.50:4000)", text: $serverUrl, isUrl: true)
                                fieldBox("Username or email (blank for Home Mode)", text: $username)

                                SecureField("Password", text: $password)
                                    .padding(13)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(MuseTheme.surfaceElevated)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(MuseTheme.hairline, lineWidth: 1)
                                            )
                                    )

                                Button {
                                    Task { await submitLogin() }
                                } label: {
                                    Group {
                                        if busy {
                                            ProgressView().tint(.white)
                                        } else {
                                            Text("Connect to Server")
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                }
                                .buttonStyle(MusePrimaryButtonStyle())
                                .disabled(busy || serverUrl.isEmpty)
                            }
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(MuseTheme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .stroke(MuseTheme.hairline, lineWidth: 1)
                                )
                        )

                        if let errorText {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                Text(errorText)
                                    .font(.footnote)
                                    .foregroundStyle(.red.opacity(0.95))
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        // Local Wi-Fi Bonjour Auto-Discovery
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("Nearby LAN Servers", systemImage: "wifi")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(MuseTheme.brandCyan)
                                Spacer()
                                if bonjour.isScanning {
                                    ProgressView().controlSize(.small).tint(MuseTheme.brandCyan)
                                }
                            }
                            if bonjour.servers.isEmpty {
                                Text("Listening for local Muse 360 servers over Bonjour (_muse._tcp)…")
                                    .font(.caption)
                                    .foregroundStyle(MuseTheme.secondaryText)
                            } else {
                                ForEach(bonjour.servers) { srv in
                                    Button {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        serverUrl = srv.url
                                        mode = .login
                                    } label: {
                                        HStack(spacing: 12) {
                                            MuseLogoMark(size: 32, showTileBackground: true)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(srv.name)
                                                    .font(.subheadline.bold())
                                                    .foregroundStyle(MuseTheme.primaryText)
                                                Text(srv.url)
                                                    .font(.caption)
                                                    .foregroundStyle(MuseTheme.brandCyan)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption.bold())
                                                .foregroundStyle(MuseTheme.secondaryText)
                                        }
                                        .padding(12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(MuseTheme.surfaceElevated)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(MuseTheme.hairline, lineWidth: 1)
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(MuseTheme.surface.opacity(0.85))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .stroke(MuseTheme.hairline, lineWidth: 1)
                                )
                        )
                    }
                    .frame(maxWidth: 500)
                    .frame(maxWidth: .infinity)
                    .padding(20)
                }
            }
            .onAppear { bonjour.start() }
            .onDisappear { bonjour.stop() }
            .sheet(isPresented: $showScanner) {
                QRScannerSheet { scanned in
                    showScanner = false
                    pairUriOrCode = scanned
                    Task { await submitPairCode() }
                }
            }
        }
    }

    private func fieldBox(_ placeholder: String, text: Binding<String>, isUrl: Bool = false) -> some View {
        TextField(placeholder, text: text)
            .keyboardType(isUrl ? .URL : .default)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(13)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(MuseTheme.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(MuseTheme.hairline, lineWidth: 1)
                    )
            )
    }

    private func submitPairCode() async {
        busy = true
        errorText = nil
        defer { busy = false }
        let input = pairUriOrCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if let parsed = PairingURIParser.parse(input) {
            await appState.redeemPairing(parsed)
            return
        }
        let cleanUrl = serverUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanUrl.isEmpty else {
            errorText = "Enter your Muse Server URL or scan/paste the full musemusic://pair URI."
            return
        }
        let payload = MobilePairingPayload(code: input, lanUrl: cleanUrl, publicUrl: nil, serverName: nil, serverId: nil)
        await appState.redeemPairing(payload)
    }

    private func submitLogin() async {
        busy = true
        errorText = nil
        defer { busy = false }
        do {
            try await appState.login(baseUrl: serverUrl, username: username, password: password)
        } catch {
            errorText = error.localizedDescription
        }
    }
}

private struct QRScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onScanned: (String) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                QRCameraPreview(onFound: onScanned)
                    .ignoresSafeArea()
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(MuseTheme.brandGradient, lineWidth: 3.5)
                    .frame(width: 240, height: 240)
            }
            .navigationTitle("Scan Muse QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct QRCameraPreview: UIViewControllerRepresentable {
    let onFound: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerController {
        let vc = QRScannerController()
        vc.onFound = onFound
        return vc
    }

    func updateUIViewController(_ uiViewController: QRScannerController, context: Context) {}
}

private final class QRScannerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onFound: ((String) -> Void)?
    private let session = AVCaptureSession()
    private var didEmit = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            let label = UILabel()
            label.text = "Camera unavailable on this device.\nPaste the pairing URI or code instead."
            label.textColor = .secondaryLabel
            label.numberOfLines = 0
            label.textAlignment = .center
            label.frame = view.bounds
            label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(label)
            return
        }
        session.addInput(input)
        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
        }
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.frame = view.layer.bounds
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)
        let capSession = session
        DispatchQueue.global(qos: .userInitiated).async {
            capSession.startRunning()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        let capSession = session
        DispatchQueue.global(qos: .userInitiated).async {
            capSession.stopRunning()
        }
    }

    nonisolated func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard let first = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let str = first.stringValue else { return }
        Task { @MainActor [weak self] in
            guard let self, !self.didEmit else { return }
            self.didEmit = true
            self.onFound?(str)
        }
    }
}
