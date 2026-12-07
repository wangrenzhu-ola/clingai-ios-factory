import SwiftUI
import UIKit

enum ZNChrome {
    static func apply() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(ZNPalette.pageWash)
        nav.titleTextAttributes = [.foregroundColor: UIColor(ZNPalette.ink)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(ZNPalette.ink)]
        nav.shadowColor = UIColor(ZNPalette.cardStroke)

        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(ZNPalette.amberDeep)

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor.white.withAlphaComponent(0.96)
        tab.shadowColor = UIColor(ZNPalette.cardStroke)
        UITabBar.appearance().standardAppearance = tab
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = tab
        }
        UITabBar.appearance().tintColor = UIColor(ZNPalette.amberDeep)
        UITabBar.appearance().unselectedItemTintColor = UIColor(ZNPalette.inkMuted)
    }
}
