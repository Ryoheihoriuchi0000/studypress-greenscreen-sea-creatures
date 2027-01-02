import StoreKit
import SwiftUI

struct PointsView: View {
    @ObservedObject private var wallet = WalletService.shared
    @State private var showPlus = false
    @State private var asking: Item?

    private enum Item: Equatable {
        case avatar(DecoAvatar), bubble(BubbleColor)

        var label: String {
            switch self {
            case let .avatar(a): return "「\(a.label)」のアバター"
            case let .bubble(b): return "「\(b.label)」の吹き出し"
            }
        }
    }

    var body: some View {
        ZStack {
            UtaBackground()
            if let state = wallet.state {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        balance(state.points)
                        avatars(state)
                        bubbles(state)
                        tips(state)
                        packs(state)
                        Text("ポイントと買った物は、同じApple IDなら機種を変えても戻ります。ポイントは現金に換えられません。")
                            .font(.utaCaption(11))
                            .foregroundStyle(Color.utaTextMuted)
                            .padding(.top, 14)
                            .padding(.horizontal, 2)
                        NavigationLink("利用規約・特定商取引法に基づく表示") { TermsView() }
                            .font(.utaCaption(12))
                            .tint(Color.utaAccentSoft)
                            .padding(.top, 10)
                            .padding(.horizontal, 2)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
                    .padding(.bottom, 28)
                }
            } else {
                ProgressView().tint(Color.utaAccentSoft)
            }

            if wallet.busy {
                Color.black.opacity(0.35).ignoresSafeArea()
                ProgressView().tint(Color.utaAccentSoft)
            }
        }
        .navigationTitle("ポイント")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .task {
            await wallet.refresh()
            await wallet.loadProducts()
        }
        .sheet(isPresented: $showPlus) { PlusView() }
        .confirmationDialog(
            asking?.label ?? "",
            isPresented: .init(get: { asking != nil }, set: { if !$0 { asking = nil } }),
            titleVisibility: .visible, presenting: asking
        ) { item in
            Button("手に入れる") { Task { await get(item) } }
            Button("キャンセル", role: .cancel) {}
        } message: { item in
            Text("\(price(item))ポイントで手に入れますか？")
        }
        .alert("お知らせ", isPresented: .init(
            get: { wallet.notice != nil && !showPlus },
            set: { if !$0 { wallet.notice = nil } }
        )) {
            Button("OK") { wallet.notice = nil }
        } message: {
            Text(wallet.notice ?? "")
        }
    }

    // MARK: - 残高

    private func balance(_ points: Int) -> some View {
        HStack(spacing: 13) {
            PointCoin(size: 34)
            VStack(alignment: .leading, spacing: 0) {
                Text("今のポイント")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.utaTextSecondary)
                Text("\(points)")
                    .font(.utaTitle(28))
                    .foregroundStyle(Color.utaTextPrimary)
                    .contentTransition(.numericText())
                    .animation(.default, value: points)
            }
            Spacer()
            Button { showPlus = true } label: {
                HStack(spacing: 6) {
                    PhIcon("ph-crown-simple", 16)
                    Text("Plus").font(.utaTitle(15))
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(Color.utaGold)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .overlay(Capsule().strokeBorder(Color.utaGold.opacity(0.6), lineWidth: 1.5))
                .contentShape(Capsule())
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - 使う

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.utaTitle(15))
            .foregroundStyle(Color.utaTextPrimary)
            .padding(.top, 17)
            .padding(.bottom, 10)
            .padding(.leading, 2)
    }

    private static let four = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    private func avatars(_ state: WalletService.Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("アバター")
            LazyVGrid(columns: Self.four, spacing: 8) {
                ForEach(DecoAvatar.allCases.filter { state.catalog.avatars[$0.rawValue] != nil }) { a in
                    tile(.avatar(a), owned: wallet.owns("avatar", a.rawValue),
                         using: wallet.deco.avatarKind == a) {
                        AvatarView(symbol: a.symbol, name: "", seed: "", size: 58)
                            .padding(2)
                    }
                }
            }
        }
    }

    private func bubbles(_ state: WalletService.Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("吹き出しの色")
            LazyVGrid(columns: Self.four, spacing: 8) {
                ForEach(BubbleColor.allCases.filter { state.catalog.bubbles[$0.rawValue] != nil }) { b in
                    tile(.bubble(b), owned: wallet.owns("bubble", b.rawValue),
                         using: wallet.deco.bubbleColor == b) {
                        Text("やあ")
                            .font(.utaBody(14))
                            .foregroundStyle(Color.utaTextPrimary)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 8)
                            .background(b.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
    }

    private func tile(_ item: Item, owned: Bool, using: Bool,
                      @ViewBuilder picture: () -> some View) -> some View {
        Button {
            Haptics.light()
            if !owned { asking = item } else { Task { await toggle(item, off: using) } }
        } label: {
            VStack(spacing: 9) {
                picture()
                if owned {
                    Text(using ? "使用中" : "使う")
                        .font(.utaTitle(13))
                        .foregroundStyle(using ? Color.utaAccentSoft : Color.utaTextSecondary)
                } else {
                    priceTag(price(item))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
            .padding(.bottom, 10)
            .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                if using {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.utaAccentSoft, lineWidth: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.label)
    }

    private func priceTag(_ n: Int) -> some View {
        HStack(spacing: 4) {
            PointCoin(size: 13)
            Text("\(n)").font(.utaTitle(13)).foregroundStyle(Color.utaTextPrimary)
        }
    }

    private func price(_ item: Item) -> Int {
        switch item {
        case let .avatar(a): return wallet.state?.catalog.avatars[a.rawValue] ?? 0
        case let .bubble(b): return wallet.state?.catalog.bubbles[b.rawValue] ?? 0
        }
    }

    private func get(_ item: Item) async {
        let ok: Bool
        switch item {
        case let .avatar(a): ok = await wallet.buy(avatar: a)
        case let .bubble(b): ok = await wallet.buy(bubble: b)
        }
        if ok { Haptics.success() }
    }

    private func toggle(_ item: Item, off: Bool) async {
        switch item {
        case let .avatar(a): await wallet.equip(avatar: off ? nil : a)
        case let .bubble(b): await wallet.equip(bubble: off ? nil : b)
        }
    }

    private func tips(_ state: WalletService.Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("チップ")
            LazyVGrid(columns: Self.four, spacing: 8) {
                ForEach(Tip.allCases) { tip in
                    VStack(spacing: 5) {
                        PhIcon(tip.icon, 28)
                            .foregroundStyle(Color.utaAccentSoft)
                            .frame(height: 30)
                        Text(tip.label)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.utaTextSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        priceTag(state.catalog.tips[tip.rawValue] ?? 0)
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    // MARK: - 買う

    private func packs(_ state: WalletService.Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("ポイントを買う")
            HStack(spacing: 8) {
                ForEach(state.catalog.packs.sorted { $0.value < $1.value }, id: \.key) { id, n in
                    let product = wallet.products[id]
                    Button { Task { await wallet.purchase(id) } } label: {
                        VStack(spacing: 5) {
                            PointCoin(size: 22)
                            (Text("\(n)").font(.utaTitle(19))
                                + Text(" ポイント").font(.utaCaption(11)))
                                .foregroundStyle(Color.utaTextPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text(product?.displayPrice ?? "―")
                                .font(.utaTitle(13))
                                .foregroundStyle(Color.utaTextPrimary)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 4)
                                .background(product == nil ? Color.utaSurface : Color.utaAccent,
                                            in: Capsule())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 4)
                        .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(product == nil || wallet.busy)
                }
            }
        }
    }
}

struct PlusView: View {
    @ObservedObject private var wallet = WalletService.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var productID: String? { wallet.state?.catalog.plus.keys.first }
    private var product: Product? { productID.flatMap { wallet.products[$0] } }
    private var monthly: Int { wallet.state?.catalog.plus.values.first ?? 0 }

    var body: some View {
        NavigationStack {
            ZStack {
                UtaBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        card
                        avatars
                        action
                        footer
                    }
                    .padding(18)
                }
            }
            .navigationTitle("うたかたPlus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("閉じる")
                }
            }
        }
        .tint(Color.utaAccentSoft)
        .preferredColorScheme(.dark)
        .task { await wallet.loadProducts() }
        .alert("お知らせ", isPresented: .init(
            get: { wallet.notice != nil }, set: { if !$0 { wallet.notice = nil } }
        )) {
            Button("OK") { wallet.notice = nil }
        } message: {
            Text(wallet.notice ?? "")
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 7) {
                    PhIcon("ph-crown-simple", 19).foregroundStyle(Color.utaGold)
                    Text("うたかたPlus").font(.utaTitle(17)).foregroundStyle(Color.utaTextPrimary)
                }
                Spacer()
                if let product {
                    Text("月額\(product.displayPrice)")
                        .font(.utaTitle(15)).foregroundStyle(Color.utaGold)
                }
            }
            ForEach(["広告なし", "毎月\(monthly)ポイント", "Plus限定のアバター"], id: \.self) { line in
                HStack(spacing: 7) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.utaAccentSoft)
                    Text(line).font(.utaBody(14)).foregroundStyle(Color.utaTextPrimary)
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(colors: [Color.utaAccentDim, Color(hex: "234A6D")],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(Color.utaGold.opacity(0.6), lineWidth: 1.5))
    }

    private var avatars: some View {
        HStack(spacing: 8) {
            ForEach((wallet.state?.catalog.plusAvatars ?? []).compactMap(DecoAvatar.init(rawValue:))) { a in
                let using = wallet.deco.avatarKind == a
                Button {
                    Task { await wallet.equip(avatar: using ? nil : a) }
                } label: {
                    VStack(spacing: 9) {
                        AvatarView(symbol: a.symbol, name: "", seed: "", size: 58).padding(2)
                        Text(using ? "使用中" : (wallet.state?.plus == true ? "使う" : a.label))
                            .font(.utaTitle(13))
                            .foregroundStyle(using ? Color.utaAccentSoft : Color.utaTextSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(wallet.state?.plus != true)
                .accessibilityLabel("「\(a.label)」のアバター")
            }
        }
    }

    @ViewBuilder private var action: some View {
        if wallet.isPlus {
            Button {
                openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
            } label: {
                label("サブスクリプションの管理", on: false)
            }
        } else {
            Button {
                if let productID { Task { await wallet.purchase(productID) } }
            } label: {
                label(wallet.busy ? "お待ちください" : "うたかたPlusに入る", on: product != nil)
            }
            .disabled(product == nil || wallet.busy)
        }
    }

    private func label(_ text: String, on: Bool) -> some View {
        Text(text)
            .font(.utaTitle(17))
            .foregroundStyle(Color.utaTextPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(on ? Color.utaAccent : Color.utaSurface, in: Capsule())
    }

    private var footer: some View {
        VStack(spacing: 12) {
            Text("1か月ごとに自動で更新されます。解約は、更新日の24時間前までにApp Storeの「サブスクリプション」からできます。解約しても、ポイントと買った物は残ります。")
                .font(.utaCaption(11))
                .foregroundStyle(Color.utaTextMuted)
            HStack(spacing: 20) {
                Button("購入を復元") { Task { await wallet.restore() } }
                NavigationLink("利用規約") { TermsView() }
                Link("プライバシーポリシー", destination: Legal.privacyPolicyURL)
            }
            .font(.utaCaption(12))
        }
    }
}
