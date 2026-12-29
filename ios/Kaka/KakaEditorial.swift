import SwiftUI

struct VavaWordmark: View {
    private static let artwork = Bundle.main.url(forResource: "VavaWordmark", withExtension: "png")
        .flatMap { UIImage(contentsOfFile: $0.path) }

    static var header: some View {
        VavaWordmark()
            .frame(maxWidth: 90)
            .frame(height: 34)
            .foregroundStyle(LinearGradient(colors: [KakaTheme.sky, KakaTheme.cobalt, KakaTheme.accent],
                                            startPoint: .topLeading, endPoint: .bottomTrailing))
            .accessibilityLabel("Vava")
    }

    var body: some View {
        if let artwork = Self.artwork {
            Image(uiImage: artwork)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
        } else {
            Text(verbatim: "Vava")
                .font(.title.bold().italic())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }
}

struct VavaBubbles: View {
    let width: CGFloat

    var body: some View {
        Image("VavaBubbles")
            .resizable()
            .scaledToFit()
            .frame(width: width, height: width / 1.5)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

// Keep the wordmark as the main colour accent. Small actions need a steady contrast.
struct VavaPrimarySurface<S: InsettableShape>: View {
    let shape: S

    var body: some View {
        shape.fill(KakaTheme.cobalt)
    }
}

// Keep the brand in the scrolling content so a pinned channel picker stays compact.
struct KakaMasthead<Actions: View>: View {
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        HStack(spacing: 10) {
            GeometryReader { available in
                HStack(spacing: 5) {
                    if available.size.width >= 120 {
                        VavaBubbles(width: min(48, available.size.width * 0.32))
                    }
                    VavaWordmark.header
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .frame(height: 44)
            actions().fixedSize(horizontal: true, vertical: false)
        }
        .frame(minHeight: 44)
    }
}

struct VavaSelectionLine: View {
    let tint: Color

    var body: some View {
        Capsule()
            .fill(tint)
            .frame(width: 20, height: 3)
            .accessibilityHidden(true)
    }
}

struct KakaChannelLabel: View {
    let title: String
    let selected: Bool
    let tint: Color
    let selection: Namespace.ID
    var count = 0

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.headline.weight(.bold))
                .tracking(-0.25)
                .foregroundStyle(selected ? tint : KakaTheme.muted)
            if count > 0 {
                Text(count.formatted())
                    .font(.caption2.bold().monospacedDigit())
                    .foregroundStyle(KakaTheme.base)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(tint, in: Capsule())
                    .accessibilityHidden(true)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .frame(minWidth: 44, minHeight: 46)
        .overlay(alignment: .bottom) {
            if selected {
                VavaSelectionLine(tint: tint)
                    .matchedGeometryEffect(id: "active-channel", in: selection)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
    }
}

// Fit complete titles first. At larger type sizes the same controls scroll to the selection.
struct VavaCategoryBar<Item: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var height
    @Namespace private var indicator
    let items: [Item]
    let selected: Item
    var tint: Color = KakaTheme.accent
    let title: (Item) -> String
    var label: ((Item) -> String)? = nil
    let select: (Item) -> Void

    var body: some View {
        if #available(iOS 16.0, *) {
            ViewThatFits(in: .horizontal) {
                choices(items, expand: true)
                if items.count == 4 && height != .compact {
                    VStack(spacing: 4) {
                        choices(Array(items.prefix(2)), expand: true)
                        choices(Array(items.suffix(2)), expand: true)
                    }
                }
                scrollingChoices
            }
        } else {
            scrollingChoices
        }
    }

    private var scrollingChoices: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                choices(items, expand: false)
            }
            .onAppear { reader.scrollTo(selected) }
            .onChange(of: selected) { reader.scrollTo($0) }
        }
    }

    private func choices(_ items: [Item], expand: Bool) -> some View {
        HStack(spacing: expand ? 14 : 20) {
            ForEach(items, id: \.self) { item in
                Button { select(item) } label: {
                    KakaChannelLabel(title: title(item), selected: selected == item,
                                     tint: tint, selection: indicator)
                        .frame(maxWidth: expand ? .infinity : nil)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel(label?(item) ?? title(item))
                .accessibilityAddTraits(selected == item ? .isSelected : [])
                .id(item)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: selected)
    }
}

struct KakaSectionHeading: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(.title3, design: .rounded).bold())
            .tracking(-0.3)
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

enum VavaSheetArt {
    case live, voice, studio, gift, account
}

// Full pages and short decisions share the same quiet, opaque navigation area.
private struct VavaDialogKey: EnvironmentKey { static let defaultValue = false }
private extension EnvironmentValues {
    var vavaDialog: Bool {
        get { self[VavaDialogKey.self] }
        set { self[VavaDialogKey.self] = newValue }
    }
}

struct VavaSheetHeader<Tools: View>: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vavaDialog) private var isDialog
    @Environment(\.dynamicTypeSize) private var typeSize
    let title: String
    let art: VavaSheetArt
    let locked: Bool
    var subtitle: String? = nil
    var portrait: URL? = nil
    var compact = false
    var maxWidth: CGFloat = 640
    var closeLabel = "Close"
    var showsBackButton = true
    var onBack: (() -> Void)? = nil
    @ViewBuilder let tools: () -> Tools

    var body: some View {
        HStack(spacing: 10) {
            if let onBack {
                KakaBackButton(action: onBack).disabled(locked)
            } else if showsBackButton && !isDialog {
                KakaBackButton { dismiss() }.disabled(locked)
            }
            if let portrait, typeSize < .xxLarge {
                KakaPortrait(url: portrait, size: compact ? 38 : 50)
                    .padding(2)
                    .background(KakaTheme.surface, in: Circle())
            }
            if art == .gift && typeSize >= .xxLarge {
                VStack(alignment: .leading, spacing: 6) {
                    heading
                    tools()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                heading
                Spacer(minLength: 0)
                tools()
            }
            if (isDialog || !showsBackButton) && onBack == nil {
                KakaStageIconButton(title: closeLabel, artwork: "line-close.png", floating: true) {
                    dismiss()
                }
                .disabled(locked)
                .fixedSize()
            }
        }
        .foregroundStyle(KakaTheme.ink)
        .padding(.horizontal, 18)
        .padding(.vertical, compact ? 6 : 9)
        .frame(maxWidth: maxWidth, minHeight: compact ? 56 : 62)
        .frame(maxWidth: .infinity)
        .background(KakaTheme.base)
    }

    private var heading: some View {
        let canWrap = !compact && typeSize >= .xxLarge
        return VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(compact ? .headline : .title2, design: .rounded).bold())
                .tracking(-0.5)
                .lineLimit(canWrap ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(KakaTheme.ink.opacity(0.82))
            }
        }
    }
}

struct VavaSheetPresentation: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize
    var fraction: CGFloat = 0.60
    var height: CGFloat? = nil
    var fullPage = false

    // A short decision stays near the middle of its available pane. Room overlays
    // remain presentations so their live media and chat owners stay mounted.
    @ViewBuilder
    func body(content: Content) -> some View {
        if fullPage {
            content.environment(\.vavaDialog, false)
        } else if #available(iOS 16.4, *) {
            GeometryReader { geometry in
                let bounds = geometry.size
                let compact = bounds.height < 470 || typeSize >= .xxLarge
                let proposed = height ?? max(396, bounds.height * fraction)
                let cardHeight = compact ? bounds.height : min(bounds.height - 28, proposed)
                content
                    .environment(\.vavaDialog, true)
                    .frame(width: min(540, max(0, bounds.width - (compact ? 0 : 28))),
                           height: max(0, cardHeight))
                    .clipShape(RoundedRectangle(cornerRadius: compact ? 0 : 26, style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(KakaTheme.ink.opacity(0.32).ignoresSafeArea())
            .presentationBackground(.clear)
            .presentationDragIndicator(.hidden)
        } else {
            content
        }
    }
}

struct VavaSheetFrame<Header: View, Content: View>: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sheetID = UUID()
    var scrolls = true
    var maxWidth: CGFloat = 640
    var spacing: CGFloat = 14
    @ViewBuilder let header: () -> Header
    @ViewBuilder let content: () -> Content

    var body: some View {
        KakaNativePane {
            if scrolls {
                GeometryReader { viewport in
                    // Keep the same fields mounted when a keyboard or a fold shortens the sheet.
                    let pin = viewport.size.height >= 400 && typeSize < .xxLarge
                    ScrollView {
                        LazyVStack(spacing: 0, pinnedViews: pin ? [.sectionHeaders] : []) {
                            Section {
                                panelContent
                            } header: {
                                header()
                            }
                        }
                    }
                }
            } else {
                VStack(spacing: 0) {
                    header()
                    panelContent
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .foregroundStyle(KakaTheme.ink)
        .background(KakaTheme.base.ignoresSafeArea(.container))
        .environment(\.colorScheme, .light)
        .onAppear { store.setSheet(sheetID, presented: true) }
        .onDisappear { store.setSheet(sheetID, presented: false) }
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: spacing, content: content)
            .padding(.horizontal, 18)
            .padding(.top, scrolls ? 16 : 6)
            .padding(.bottom, scrolls ? 22 : 10)
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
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
    var personal = false
    var expandedPortrait = false
    var metadata: String? = nil
    var profileID: Int64? = nil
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
        .fullScreenCover(item: $photos) { KakaPhotoViewer(album: $0) }
    }

    private var identityCover: some View {
        KakaEditorialPhoto(asset: "VavaDaybreak")
            .overlay {
                if let cover, KakaNativeImage.canDisplay(cover) {
                    GeometryReader { frame in
                        KakaRelayImage(url: cover) { phase in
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
        let side: CGFloat = narrow || textSize.isAccessibilitySize ? 62 : (expandedPortrait ? 94 : (personal ? 88 : 82))
        return VStack(alignment: .leading, spacing: 8) {
            if coverBleed > 0 {
                identityCover
                    .frame(height: coverTop + 150)
                    .padding(.horizontal, -coverBleed)
            } else {
                identityCover
                    .aspectRatio(personal ? 2.3 : 2.65, contentMode: .fit)
                    .frame(minHeight: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            HStack(alignment: .bottom, spacing: 8) {
                if let portrait, KakaNativeImage.canDisplay(portrait) {
                    Button {
                        photos = KakaPhotoAlbum(images: [portrait], start: 0, author: profileID, name: name)
                    } label: {
                        KakaPortrait(url: portrait, size: side)
                            .padding(4)
                            .background(KakaTheme.base, in: Circle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel("View profile photo")
                } else if personal || expandedPortrait, let first = name.first {
                    Text(String(first).uppercased())
                        .font(.system(size: side * 0.48, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(KakaTheme.accent)
                        .frame(width: side, height: side)
                        .background(KakaTheme.control, in: Circle())
                        .padding(4)
                        .background(KakaTheme.base, in: Circle())
                        .accessibilityHidden(true)
                } else {
                    KakaPortrait(url: nil, size: side)
                        .padding(4)
                        .background(KakaTheme.base, in: Circle())
                }
                Spacer(minLength: 0)
                if !narrow { accessory() }
            }
            .padding(.leading, personal || expandedPortrait ? 0 : 12)
            .padding(.top, -side * 0.48)
            if narrow { accessory() }
            if !name.isEmpty {
                Text(verbatim: name)
                    .font(.title.bold())
                    .tracking(expandedPortrait ? 0 : -0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            if let metadata, !metadata.isEmpty {
                Text(verbatim: metadata).font(.subheadline.weight(.medium)).foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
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
                    KakaGlyph(icon, size: 22)
                        .foregroundStyle(tint)
                        .frame(height: 28)
                    Spacer(minLength: 4)
                    KakaGlyph("next", size: 14)
                        .foregroundStyle(KakaTheme.muted)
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
            .background(expanded ? tint.opacity(0.10) : KakaTheme.surface,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
    var author: Int64? = nil
    var name = ""
    var postID: Int64? = nil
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
                    if album.postID != nil || album.author != nil {
                        let reference = album.postID.map { "Post #\($0) · photo \(page + 1)" } ?? "Profile photo"
                        VavaSafetyButton(userID: album.author, name: album.name, context: reference,
                                         subject: "photo", placement: .toolbar)
                    }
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
        .onChange(of: store.blockedMemberIDs) { ids in
            if let author = album.author, ids.contains(author) { dismiss() }
        }
        .onAppear { store.setSheet(album.id, presented: true) }
        .onDisappear { store.setSheet(album.id, presented: false) }
        .environment(\.colorScheme, .dark)
    }
}
