import UIKit
import WebKit

class ViewController: UIViewController, WKNavigationDelegate {

    private let urlOnline = "https://jamils80.github.io/cbt-smeksapur/"
    private let urlOfflineDomain = "http://cbt.smeksapur.local/cbt/"
    private let defaultIpOffline = "192.172.3.200"
    private let autoMinimizeDelay: TimeInterval = 3.0

    private var webView: WKWebView!
    private var btnSwitch: UIButton!
    private var btnWidthConstraint: NSLayoutConstraint!
    private var minimizeTimer: Timer?
    private var isModeExpanded = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        setupWebView()
        setupFloatingModeButton()
        expandTombolMode()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.tampilkanDialogPilihMode()
        }
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent() // Tanpa cache lama
        config.allowsInlineMediaPlayback = true

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func setupFloatingModeButton() {
        btnSwitch = UIButton(type: .system)
        btnSwitch.setTitle("⇄ Mode", for: .normal)
        btnSwitch.titleLabel?.font = UIFont.boldSystemFont(ofSize: 12)
        btnSwitch.setTitleColor(.white, for: .normal)
        btnSwitch.backgroundColor = UIColor(red: 30/255, green: 58/255, blue: 138/255, alpha: 0.88)
        btnSwitch.layer.borderWidth = 1
        btnSwitch.layer.borderColor = UIColor.white.withAlphaComponent(0.4).cgColor

        // Sudut kiri rata menempel tepi layar, sudut kanan melengkung
        btnSwitch.layer.cornerRadius = 16
        btnSwitch.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        btnSwitch.layer.shadowColor = UIColor.black.cgColor
        btnSwitch.layer.shadowOpacity = 0.25
        btnSwitch.layer.shadowOffset = CGSize(width: 0, height: 3)
        btnSwitch.layer.shadowRadius = 4

        btnSwitch.translatesAutoresizingMaskIntoConstraints = false
        btnSwitch.addTarget(self, action: #selector(handleSwitchTapped), for: .touchUpInside)
        view.addSubview(btnSwitch)

        btnWidthConstraint = btnSwitch.widthAnchor.constraint(equalToConstant: 82)
        NSLayoutConstraint.activate([
            btnSwitch.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            btnSwitch.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            btnSwitch.heightAnchor.constraint(equalToConstant: 36),
            btnWidthConstraint
        ])
    }

    @objc private func handleSwitchTapped() {
        if !isModeExpanded {
            expandTombolMode()
        } else {
            expandTombolMode()
            tampilkanDialogPilihMode()
        }
    }

    private func expandTombolMode() {
        minimizeTimer?.invalidate()
        isModeExpanded = true
        btnSwitch.setTitle("⇄ Mode", for: .normal)
        btnWidthConstraint.constant = 82

        UIView.animate(withDuration: 0.22) {
            self.btnSwitch.alpha = 1.0
            self.view.layoutIfNeeded()
        }

        minimizeTimer = Timer.scheduledTimer(withTimeInterval: autoMinimizeDelay, repeats: false) { [weak self] _ in
            self?.minimizeTombolMode()
        }
    }

    private func minimizeTombolMode() {
        minimizeTimer?.invalidate()
        isModeExpanded = false
        btnSwitch.setTitle("⇄", for: .normal)
        btnWidthConstraint.constant = 38

        UIView.animate(withDuration: 0.25) {
            self.btnSwitch.alpha = 0.75
            self.view.layoutIfNeeded()
        }
    }

    private func tampilkanDialogPilihMode() {
        let savedIp = UserDefaults.standard.string(forKey: "custom_ip_offline") ?? defaultIpOffline
        let alert = UIAlertController(title: "Pilih Server Ujian CBT Siswa", message: nil, preferredStyle: .alert)

        alert.addAction(UIAlertAction(title: "🌐 Mode Online (Internet / GitHub)", style: .default) { _ in
            self.expandTombolMode()
            self.muatServer(self.urlOnline)
        })

        alert.addAction(UIAlertAction(title: "📡 Mode Offline LAN (cbt.smeksapur.local)", style: .default) { _ in
            self.expandTombolMode()
            self.muatServer(self.urlOfflineDomain)
        })

        alert.addAction(UIAlertAction(title: "🔌 Mode Offline IP (\(savedIp))", style: .default) { _ in
            self.expandTombolMode()
            self.muatServer(self.formatUrlSiswa(savedIp))
        })

        alert.addAction(UIAlertAction(title: "⚙️ Ubah IP Address Server Offline", style: .default) { _ in
            self.tampilkanDialogInputIP(currentIp: savedIp)
        })

        present(alert, animated: true)
    }

    private func tampilkanDialogInputIP(currentIp: String) {
        let alert = UIAlertController(
            title: "Pengaturan IP Server Offline",
            message: "Masukkan IP Address atau alamat folder server lokal:",
            preferredStyle: .alert
        )

        alert.addTextField { tf in
            tf.placeholder = "Contoh: 192.172.3.200 atau 192.168.1.10/cbt"
            tf.text = currentIp
            tf.keyboardType = .URL
            tf.autocapitalizationType = .none
        }

        alert.addAction(UIAlertAction(title: "Batal", style: .cancel) { _ in
            self.tampilkanDialogPilihMode()
        })

        alert.addAction(UIAlertAction(title: "Simpan & Hubungkan", style: .default) { _ in
            var ipBaru = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if ipBaru.isEmpty { ipBaru = self.defaultIpOffline }
            UserDefaults.standard.set(ipBaru, forKey: "custom_ip_offline")
            self.expandTombolMode()
            self.muatServer(self.formatUrlSiswa(ipBaru))
        })

        present(alert, animated: true)
    }

    private func formatUrlSiswa(_ rawIp: String) -> String {
        var clean = rawIp.replacingOccurrences(of: "^https?://", with: "", options: .regularExpression)
        while clean.hasSuffix("/") { clean.removeLast() }
        return "http://\(clean)/"
    }

    private func muatServer(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 30)
        webView.load(request)
    }

    deinit {
        minimizeTimer?.invalidate()
    }
}
