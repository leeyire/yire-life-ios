import SwiftUI
import Capacitor
import LocalAuthentication

public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        YireBridgeViewController()
    }

    public func updateUIViewController(_ vc: CAPBridgeViewController, context: Context) {}
}

/// Capacitor 9는 npm 플러그인만 자동 등록하므로, 앱 타깃에 직접 넣은 로컬 플러그인은
/// 브리지가 만들어진 직후(capacitorDidLoad)에 인스턴스로 등록한다.
final class YireBridgeViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        bridge?.registerPluginInstance(YireFaceIdPlugin())
    }
}

/// 네이티브 Face ID 브리지 (외부 의존성 없이 LocalAuthentication만 사용).
///
/// JS: window.Capacitor.Plugins.YireFaceId
///   - isAvailable() -> Promise<{ available: boolean, biometryType: 'faceID' | 'touchID' | 'none' }>
///   - authenticate({ reason? }) -> Promise<{ ok: true } | { ok: false, reason: string }>
///
/// 실패·취소·폴백(PIN으로 입력)은 reject가 아니라 resolve({ ok: false, reason })로 돌려주어
/// 웹앱이 곧바로 기존 PIN 입력으로 폴백할 수 있게 한다.
@objc(YireFaceIdPlugin)
public final class YireFaceIdPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "YireFaceIdPlugin"
    public let jsName = "YireFaceId"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "isAvailable", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "authenticate", returnType: CAPPluginReturnPromise)
    ]

    private static let defaultReason = "이땃쥐(YIRE Life) 앱 잠금을 Face ID로 해제합니다."

    @objc func isAvailable(_ call: CAPPluginCall) {
        let context = LAContext()
        var error: NSError?
        let available = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        call.resolve([
            "available": available,
            "biometryType": Self.biometryTypeName(context.biometryType)
        ])
    }

    @objc func authenticate(_ call: CAPPluginCall) {
        let requestedReason = (call.getString("reason") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let prompt = requestedReason.isEmpty ? Self.defaultReason : requestedReason
        DispatchQueue.main.async {
            let context = LAContext()
            context.localizedFallbackTitle = "PIN으로 입력"
            context.localizedCancelTitle = "취소"
            var error: NSError?
            guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
                call.resolve(["ok": false, "reason": Self.failureReason(for: error as Error?)])
                return
            }
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: prompt) { success, evaluationError in
                if success {
                    call.resolve(["ok": true])
                } else {
                    call.resolve(["ok": false, "reason": Self.failureReason(for: evaluationError)])
                }
            }
        }
    }

    private static func biometryTypeName(_ biometryType: LABiometryType) -> String {
        switch biometryType {
        case .faceID:
            return "faceID"
        case .touchID:
            return "touchID"
        default:
            return "none"
        }
    }

    private static func failureReason(for error: Error?) -> String {
        guard let error = error else {
            return "unknown"
        }
        guard let laError = error as? LAError else {
            return error.localizedDescription
        }
        switch laError.code {
        case .authenticationFailed:
            return "authenticationFailed"
        case .userCancel:
            return "userCancel"
        case .userFallback:
            return "userFallback"
        case .systemCancel:
            return "systemCancel"
        case .passcodeNotSet:
            return "passcodeNotSet"
        case .biometryNotAvailable:
            return "biometryNotAvailable"
        case .biometryNotEnrolled:
            return "biometryNotEnrolled"
        case .biometryLockout:
            return "biometryLockout"
        case .appCancel:
            return "appCancel"
        case .invalidContext:
            return "invalidContext"
        case .notInteractive:
            return "notInteractive"
        default:
            return "unknown"
        }
    }
}
