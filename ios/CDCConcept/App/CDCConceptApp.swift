import SwiftUI

@main
struct CDCConceptApp: App {
    @State private var model: AppModel

    init() {
        let model = AppModel()
        AppModel.current = model  // so "Order my usual" in Siri and Shortcuts reaches the running app
        _model = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(.brandPrimary)
        }
    }
}

enum AppTab: Hashable {
    case home, menu, drops, orders, me
}

/// Every pushed screen. Each tab keeps its own path in `AppModel.paths`,
/// so the pitch "Show me" buttons can jump straight to any screen.
enum Route: Hashable {
    case branch
    case checkout
    case order(String)
    case wallet
    case inbox
    case privacy
    case feedback(String)
    case fixed
    case signIn
    case engine
    case dish(String)
    case kitchen
    case groupLunch
    case chat
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.tab) {
            TabStack(tab: .home) { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            TabStack(tab: .menu) { MenuView() }
                .tabItem { Label("Order", systemImage: "takeoutbag.and.cup.and.straw") }
                .tag(AppTab.menu)
            TabStack(tab: .drops) { DropsView() }
                .tabItem { Label("Drops", systemImage: "sparkles") }
                .tag(AppTab.drops)
            TabStack(tab: .orders) { OrdersView() }
                .tabItem { Label("Orders", systemImage: "list.bullet.rectangle.portrait") }
                .tag(AppTab.orders)
            TabStack(tab: .me) { MeView() }
                .tabItem { Label("Me", systemImage: "person.crop.circle") }
                .tag(AppTab.me)
        }
        .dynamicTypeSize(model.easyMode ? (DynamicTypeSize.xxLarge ... .accessibility3) : (DynamicTypeSize.xSmall ... .accessibility3))
        .overlay(alignment: .bottomTrailing) {
            if model.showsOrderButton {
                FloatingOrderButton { model.startOrder() }
                    .padding(.trailing, Space.m)
                    .padding(.bottom, 64)  // sits above the tab bar
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .overlay(alignment: .bottom) { ToastView() }
        .animation(.easeOut(duration: Motion.press), value: model.showsOrderButton)
        .sheet(isPresented: $model.showTableScan) {
            TableScanSheet().environment(model)
        }
        .sheet(isPresented: $model.showModeSheet, onDismiss: { model.modeFollowUp = .none }) {
            ModeSheet().environment(model)
        }
        .sheet(isPresented: $model.showFixMap) {
            FixMapView().environment(model)
        }
        .sheet(isPresented: model.isPayingBinding) {
            PaymentFlowView().environment(model)
        }
        .task { model.applyLaunchArguments() }
    }
}

/// A tab's navigation stack, bound to that tab's path in the model.
struct TabStack<Content: View>: View {
    @Environment(AppModel.self) private var model
    let tab: AppTab
    @ViewBuilder var content: () -> Content

    var body: some View {
        NavigationStack(path: model.pathBinding(for: tab)) {
            content()
                .navigationDestination(for: Route.self) { route in
                    RouteView(route: route)
                }
        }
    }
}

struct RouteView: View {
    let route: Route

    var body: some View {
        switch route {
        case .branch: BranchPickerView()
        case .checkout: CheckoutView()
        case .order(let id): OrderDetailView(orderID: id)
        case .wallet: WalletView()
        case .inbox: InboxView()
        case .privacy: PrivacyView()
        case .feedback(let id): FeedbackView(orderID: id)
        case .fixed: FixedView()
        case .signIn: SignInView()
        case .engine: EngineView()
        case .dish(let id): DishView(itemID: id)
        case .kitchen: KitchenView()
        case .groupLunch: GroupLunchView()
        case .chat: ChatOrderView()
        }
    }
}
