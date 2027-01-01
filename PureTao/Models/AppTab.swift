import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case discover
    case cart
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .discover: return "逛逛"
        case .cart: return "购物车"
        case .profile: return "我的"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .discover: return "sparkles"
        case .cart: return "bag"
        case .profile: return "person"
        }
    }

    var activeIcon: String {
        switch self {
        case .home: return "house.fill"
        case .discover: return "sparkles"
        case .cart: return "bag.fill"
        case .profile: return "person.fill"
        }
    }

    var initialURL: URL {
        switch self {
        case .home:
            return URL(string: "https://main.m.taobao.com/")!
        case .discover:
            return URL(string: "https://s.m.taobao.com/h5")!
        case .cart:
            return URL(string: "https://h5.m.taobao.com/mlapp/cart.html")!
        case .profile:
            return URL(string: "https://h5.m.taobao.com/mlapp/mytaobao.html")!
        }
    }
}
