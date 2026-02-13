struct ManagedMenuItem: Codable, Hashable {
    let id: String
    let title: String
    let owningAppBundleID: String?
    var isHidden: Bool
    var hiddenOrder: Int?
}
