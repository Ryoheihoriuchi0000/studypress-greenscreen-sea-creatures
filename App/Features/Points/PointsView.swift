import StoreKit
import SwiftUI

struct PointsView: View {
    @ObservedObject private var wallet = WalletService.shared
    @State private var showPlus = false
    var body: some View {
        ZStack {
            UtaBackground()
            if let state = wallet.state {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        balance(state.points)
                        uses(state)
                        received
                        packs(state)
                        Text("ポイントは、同じApple IDなら機種を変えても戻ります。ポイントは現金に換えられません。")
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
            async let rank: () = wallet.loadRank()
            await wallet.loadProducts()
            await rank
        }
        .sheet(isPresented: $showPlus) { PlusView() }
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

    private func uses(_ state: WalletService.Snapshot) -> some View {
        let tips = state.catalog.tips.values.sorted()
        return VStack(alignment: .leading, spacing: 0) {
            heading("使う")
            VStack(spacing: 0) {
                row("ph-sliders-horizontal", "相手を絞る", "性別・年代・ひとことで選ぶ") { FilterPrice() }
                Divider().overlay(Color.white.opacity(0.08))
                row("ph-gift", "チップを贈る", "通話の中で相手に贈る") {
                    HStack(spacing: 4) {
                        PointCoin(size: 15)
                        Text("\(tips.first ?? 0)〜\(tips.last ?? 0)")
                            .font(.utaTitle(14)).foregroundStyle(Color.utaTextPrimary)
                    }
                }
            }
            .padding(.horizontal, 15)
            .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var received: some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("もらったチップ")
            NavigationLink { RankView() } label: {
                row("ph-trophy", "今週の人気順位",
                    wallet.rank?.me.map { "\($0.rank)位　チップ \($0.n)" } ?? "チップをもらうと順位が付く") {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.utaTextSecondary)
                }
                .padding(.horizontal, 15)
                .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func row(_ icon: String, _ title: String, _ detail: String,
                     @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: 13) {
            PhIcon(icon, 24).foregroundStyle(Color.utaAccentSoft)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.utaTitle(15)).foregroundStyle(Color.utaTextPrimary)
                Text(detail).font(.utaCaption(12)).foregroundStyle(Color.utaTextSecondary)
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.vertical, 13)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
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
            ForEach(["広告なし", "毎月\(monthly)ポイント", "相手を絞るのが1日1回無料"], id: \.self) { line in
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
            Text("1か月ごとに自動で更新されます。解約は、更新日の24時間前までにApp Storeの「サブスクリプション」からできます。解約しても、ポイントは残ります。")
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

struct RankView: View {
    @ObservedObject private var wallet = WalletService.shared
    @ObservedObject private var profiles = ProfileService.shared

    var body: some View {
        ZStack {
            UtaBackground()
            if let rank = wallet.rank {
                ScrollView {
                    VStack(spacing: 14) {
                        if rank.rows.isEmpty {
                            Text("今週はまだ誰もチップをもらっていません")
                                .font(.utaBody(14))
                                .foregroundStyle(Color.utaTextSecondary)
                                .padding(.vertical, 40)
                        } else {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(rank.rows.enumerated()), id: \.offset) { i, r in
                                    if i > 0 { Divider().overlay(Color.white.opacity(0.08)) }
                                    line(r.rank, symbol: Self.symbol(r.avatar), name: Self.name(r.name),
                                         seed: r.name, n: r.n)
                                }
                            }
                            .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        if let me = rank.me {
                            line(me.rank, symbol: profiles.me?.avatarSymbol, name: "あなた",
                                 seed: profiles.me?.id ?? "", n: me.n)
                                .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Color.utaAccentSoft, lineWidth: 1.5))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
                    .padding(.bottom, 28)
                }
                .refreshable { await wallet.loadRank() }
            } else {
                ProgressView().tint(Color.utaAccentSoft)
            }
        }
        .navigationTitle("今週の人気順位")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .task { await wallet.loadRank() }
    }

    private func line(_ rank: Int, symbol: String?, name: String, seed: String, n: Int) -> some View {
        HStack(spacing: 13) {
            Text("\(rank)")
                .font(.utaTitle(17))
                .foregroundStyle(Self.color(rank))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 32)
            AvatarView(symbol: symbol, name: name, seed: seed, size: 42)
            Text(name)
                .font(.utaTitle(15))
                .foregroundStyle(Color.utaTextPrimary)
                .lineLimit(1)
            Spacer(minLength: 8)
            HStack(spacing: 5) {
                PhIcon("ph-gift", 15).foregroundStyle(Color.utaGold)
                Text("\(n)").font(.utaTitle(14)).foregroundStyle(Color.utaTextPrimary)
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    private static func color(_ rank: Int) -> Color {
        switch rank {
        case 1: return .utaGold
        case 2: return Color(hex: "DCE6EC")
        case 3: return Color(hex: "E7A877")
        default: return .utaTextSecondary
        }
    }

    private static func symbol(_ raw: String) -> String? {
        UserProfile.avatarSymbols.contains(raw) ? raw : nil
    }
    private static func name(_ raw: String) -> String {
        if raw.isEmpty { return "名前のない人" }
        if case .blocked = ContentFilter.check(raw) { return "名前のない人" }
        if ["殺", "死ね"].contains(where: raw.contains) { return "名前のない人" }
        return raw
    }
}
