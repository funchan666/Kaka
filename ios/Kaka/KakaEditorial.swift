import SwiftUI

struct VavaBrandIcon: View {
    let size: CGFloat

    var body: some View {
        Image("VavaBrand")
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: size, maxHeight: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            .accessibilityLabel("Vava")
    }
}

// Keep the brand in the scrolling content so a pinned channel picker stays compact.
struct KakaMasthead<Actions: View>: View {
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        HStack(spacing: 10) {
            VavaBrandIcon(size: 44)
            Spacer(minLength: 0)
            actions().fixedSize(horizontal: true, vertical: false)
        }
        .frame(minHeight: 44)
    }
}

struct KakaChannelLabel: View {
    let title: String
    let selected: Bool
    let tint: Color
    let selection: Namespace.ID

    var body: some View {
        Text(title)
            .font(.system(.title3, design: .rounded).weight(.bold))
            .tracking(-0.5)
            .foregroundStyle(selected ? KakaTheme.ink : KakaTheme.muted)
            .fixedSize(horizontal: true, vertical: false)
            .frame(minWidth: 44, minHeight: 46)
            .overlay(alignment: .bottom) {
                if selected {
                    Capsule()
                        .fill(tint)
                        .frame(width: 22, height: 3)
                        .matchedGeometryEffect(id: "active-channel", in: selection)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
    }
}

struct KakaSectionHeading: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(.title2, design: .rounded).weight(.bold))
            .tracking(-0.55)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

// Size the crop to the text's actual layout, never to a device or a window.
struct KakaEditorialPhoto: View {
    let asset: String
    var alignment: Alignment = .center

    var body: some View {
        GeometryReader { proxy in
            Image(asset)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: alignment)
                .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct KakaProfileIdentity<Accessory: View>: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let portrait: URL?
    let name: String
    let style: String
    let bio: String
    var narrow = false
    var cover: URL? = nil
    var coverBleed: CGFloat = 0
    var coverTop: CGFloat = 0
    @State private var photos: KakaPhotoAlbum?
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            identityHeader
            if !bio.isEmpty {
                Text(bio)
                    .font(.subheadline)
                    .foregroundStyle(KakaTheme.ink.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .sheet(item: $photos) { KakaPhotoViewer(album: $0) }
    }

    private var identityCover: some View {
        KakaEditorialPhoto(asset: "SocialCover", alignment: .trailing)
            .overlay {
                if let cover, KakaNativeImage.canDisplay(cover) {
                    GeometryReader { frame in
                        AsyncImage(url: cover) { phase in
                            if let image = phase.image {
                                image.resizable().scaledToFill()
                                    .frame(width: frame.size.width, height: frame.size.height)
                                    .clipped()
                            }
                        }
                    }
                    .accessibilityHidden(true)
                }
            }
    }

    private var identityHeader: some View {
        let side: CGFloat = narrow || textSize.isAccessibilitySize ? 62 : 82
        return VStack(alignment: .leading, spacing: 8) {
            identityCover
                .frame(height: coverBleed > 0 ? coverTop + 144 : nil)
                .aspectRatio(coverBleed > 0 ? nil : 2.65, contentMode: .fit)
                .frame(minHeight: 112)
                .clipShape(RoundedRectangle(cornerRadius: coverBleed > 0 ? 0 : 24, style: .continuous))
                .padding(.horizontal, -coverBleed)
            HStack(alignment: .bottom, spacing: 8) {
                if let portrait, KakaNativeImage.canDisplay(portrait) {
                    Button {
                        photos = KakaPhotoAlbum(images: [portrait], start: 0)
                    } label: {
                        KakaPortrait(url: portrait, size: side)
                            .padding(4)
                            .background(KakaTheme.base, in: Circle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel("View profile photo")
                } else {
                    KakaPortrait(url: nil, size: side)
                        .padding(4)
                        .background(KakaTheme.base, in: Circle())
                }
                Spacer(minLength: 0)
                accessory()
            }
            .padding(.leading, 12)
            .padding(.top, -side * 0.48)
            if !name.isEmpty {
                Text(name)
                    .font(.system(.title, design: .rounded).weight(.heavy))
                    .tracking(-0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            if !style.isEmpty {
                Text(style).font(.subheadline.weight(.semibold)).foregroundStyle(KakaTheme.accent)
            }
        }
    }
}

struct KakaGlyph: View {
    let name: String
    let size: CGFloat

    init(_ name: String, size: CGFloat = 22) {
        self.name = name
        self.size = size
    }

    var body: some View {
        KakaNativeImage(asset: "line-\(name).png")
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct KakaPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(enabled ? (configuration.isPressed ? 0.74 : 1) : 0.67)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.965 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.78),
                       value: configuration.isPressed)
    }
}

struct KakaActionTile: View {
    let title: String
    let detail: String
    let icon: String
    let tint: Color
    var expanded = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    KakaGlyph(icon, size: 24)
                        .foregroundStyle(tint)
                        .frame(width: 40, height: 40)
                        .background(KakaTheme.surface, in: Circle())
                    Spacer(minLength: 4)
                    KakaGlyph("next", size: 15)
                        .foregroundStyle(tint)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                }
                .padding(.bottom, 5)
                Text(title).font(.headline).foregroundStyle(KakaTheme.ink)
                Text(detail).font(.caption.weight(.medium)).foregroundStyle(KakaTheme.muted)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(14)
            .background(tint.opacity(expanded ? 0.16 : 0.075),
                        in: RoundedRectangle(cornerRadius: 21, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityAddTraits(expanded ? .isSelected : [])
    }
}

struct KakaPhotoAlbum: Identifiable {
    let id = UUID()
    let images: [URL]
    let start: Int
}

struct KakaPhotoViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: KakaNativeStore
    let album: KakaPhotoAlbum
    @State private var page: Int

    init(album: KakaPhotoAlbum) {
        self.album = album
        _page = State(initialValue: album.start)
    }

    var body: some View {
        KakaNativePane {
            VStack(spacing: 4) {
                HStack {
                    Text("\(page + 1) / \(album.images.count)")
                        .font(.headline.monospacedDigit())
                        .accessibilityLabel("Photo \(page + 1) of \(album.images.count)")
                    Spacer()
                    KakaStageIconButton(title: "Close photos", artwork: "line-close.png", floating: true) {
                        dismiss()
                    }
                }
                .padding(.horizontal, 16)
                TabView(selection: $page) {
                    ForEach(album.images.indices, id: \.self) { index in
                        KakaNativeImage(asset: "line-photo.png", remote: album.images[index])
                            .scaledToFit().tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                if album.images.count > 1 {
                    ScrollViewReader { reader in
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(album.images.indices, id: \.self) { index in
                                    Button {
                                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) { page = index }
                                    } label: {
                                        KakaNativeImage(asset: "line-photo.png", remote: album.images[index])
                                            .scaledToFill().frame(width: 54, height: 54)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                            .opacity(index == page ? 1 : 0.52)
                                    }
                                    .buttonStyle(KakaPressStyle())
                                    .accessibilityLabel("Photo \(index + 1)")
                                    .accessibilityAddTraits(index == page ? .isSelected : [])
                                    .id(index)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                        .onAppear { reader.scrollTo(page, anchor: .center) }
                        .onChange(of: page) { index in
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                                reader.scrollTo(index, anchor: .center)
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .foregroundStyle(KakaTheme.ink)
        .background(Color.black.ignoresSafeArea())
        .onAppear { store.setSheet(album.id, presented: true) }
        .onDisappear { store.setSheet(album.id, presented: false) }
        .environment(\.colorScheme, .dark)
    }
}
