import Foundation
import Security

public protocol SecureCredentialStore: Sendable {
    func loadSession() -> StoredServerSession?
    func saveSession(_ session: StoredServerSession) throws
    func clearSession()
}

public struct StoredServerSession: Codable, Sendable, Equatable {
    public let serverId: String
    public let serverName: String
    public let lanUrl: String
    public let publicUrl: String?
    public let deviceId: String
    public let clientDeviceId: String
    public let deviceName: String
    public let accessToken: String
    public let refreshToken: String
    public let username: String?

    public init(
        serverId: String,
        serverName: String,
        lanUrl: String,
        publicUrl: String?,
        deviceId: String,
        clientDeviceId: String,
        deviceName: String,
        accessToken: String,
        refreshToken: String,
        username: String?
    ) {
        self.serverId = serverId
        self.serverName = serverName
        self.lanUrl = lanUrl
        self.publicUrl = publicUrl
        self.deviceId = deviceId
        self.clientDeviceId = clientDeviceId
        self.deviceName = deviceName
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.username = username
    }

    public init(from response: MobileAuthSessionResponse) {
        self.init(
            serverId: response.server.serverId,
            serverName: response.server.serverName,
            lanUrl: response.server.lanUrl,
            publicUrl: response.server.publicUrl,
            deviceId: response.deviceId,
            clientDeviceId: response.clientDeviceId,
            deviceName: response.deviceName,
            accessToken: response.accessToken,
            refreshToken: response.refreshToken,
            username: response.user?.username
        )
    }
}

public final class KeychainCredentialStore: SecureCredentialStore, @unchecked Sendable {
    private let service: String
    private let account: String

    public init(service: String = "com.muse360.music.session", account: String = "active") {
        self.service = service
        self.account = account
    }

    #if targetEnvironment(simulator)
    private var simulatorFallbackKey: String { "muse.sim.keychain.\(service).\(account)" }
    #endif

    public func loadSession() -> StoredServerSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data {
            return try? JSONDecoder().decode(StoredServerSession.self, from: data)
        }
        #if targetEnvironment(simulator)
        if status == errSecMissingEntitlement,
           let data = UserDefaults.standard.data(forKey: simulatorFallbackKey) {
            return try? JSONDecoder().decode(StoredServerSession.self, from: data)
        }
        #endif
        return nil
    }

    public func saveSession(_ session: StoredServerSession) throws {
        let data = try JSONEncoder().encode(session)
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(baseQuery as CFDictionary)
        var addQuery = baseQuery
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(addQuery as CFDictionary, nil)
        if status == errSecSuccess {
            #if targetEnvironment(simulator)
            UserDefaults.standard.removeObject(forKey: simulatorFallbackKey)
            #endif
            return
        }
        #if targetEnvironment(simulator)
        if status == errSecMissingEntitlement {
            UserDefaults.standard.set(data, forKey: simulatorFallbackKey)
            return
        }
        #endif
        throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
    }

    public func clearSession() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        #if targetEnvironment(simulator)
        UserDefaults.standard.removeObject(forKey: simulatorFallbackKey)
        #endif
    }
}

public final class InMemoryCredentialStore: SecureCredentialStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: StoredServerSession?

    public init(_ initial: StoredServerSession? = nil) {
        self.stored = initial
    }

    public func loadSession() -> StoredServerSession? {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    public func saveSession(_ session: StoredServerSession) throws {
        lock.lock()
        defer { lock.unlock() }
        stored = session
    }

    public func clearSession() {
        lock.lock()
        defer { lock.unlock() }
        stored = nil
    }
}
