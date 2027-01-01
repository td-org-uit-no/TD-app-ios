import SwiftUI

/// The kiosk page, carrying the same information as the website's
/// `pages/TDBytes/TDBytes.tsx`.
///
/// The app is mostly opened standing in front of the kiosk, so the Vipps
/// button comes straight after the intro rather than below the fold.
struct TDBytesView: View {
    @Environment(SessionStore.self) private var session
    @Environment(\.openURL) private var openURL
    @State private var showingLogin = false
    @State private var showingMap = false

    private var isKioskAdmin: Bool {
        guard let role = session.member?.role else { return false }
        return role == .admin || role == .kioskAdmin
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                TDScreenBackground()

                VStack(spacing: 0) {
                    header

                    ScrollView {
                        VStack(alignment: .leading, spacing: 28) {
                            intro
                            locationSection
                            SuggestionCard(showingLogin: $showingLogin)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                    }
                }
            }
            // The bar stays hidden: `TDPageHeader` names the page as ordinary
            // content. `KioskSuggestionsView` draws its own when pushed.
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SuggestionsRoute.self) { _ in
                KioskSuggestionsView()
            }
        }
        .tint(TD.red)
        .sheet(isPresented: $showingLogin) { LoginView() }
        .fullScreenCover(isPresented: $showingMap) { KioskMapViewer() }
    }

    /// Kiosk admins reach the suggestion list from the header, the way admins
    /// reach "new event" and "new job" on the other tabs.
    private var header: some View {
        TDPageHeader(
            "TD Bytes",
            trailing: {
                if isKioskAdmin {
                    NavigationLink(value: SuggestionsRoute()) {
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(TD.primary)
                            .frame(width: 34, height: 34)
                            .background(TD.red, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Gå til forslagsoversikt")
                }
            })
    }

    /// The kiosk's Vipps price list. A universal link, so it opens in the Vipps
    /// app when installed and in Safari otherwise.
    private static let vippsURL = URL(staticString: "https://qr.vipps.no/28/2/05/031/is9VXybzp")

    private var intro: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(
                """
                Velkommen til TD bytes, TD sin kiosk på campus! Her selger vi \
                diverse snacks, databrus og micro-mat til innkjøpspris. Sitter du \
                og grinder med en oblig og trenger en boost, har glemt matpakka \
                hjemme eller bare får lyst på en cola, stikk innom og sjekk den \
                ut! Kiosken har selvbetjening med Vipps.
                """
            )
            .font(TD.Font.body())
            .foregroundStyle(TD.cardTitle)

            vippsButton
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
        }
    }

    /// Replaces the website's QR code: on the phone that would be scanned, a
    /// button opens the same Vipps link directly.
    private var vippsButton: some View {
        Button {
            openURL(Self.vippsURL)
        } label: {
            // The artwork is one opaque capsule, so shadowing the image blurs
            // a single shape — the same cost as `TDCard`'s shadow.
            Image(TD.Asset.vippsButton)
                .resizable()
                .scaledToFit()
                // Full width would blow the artwork up to ~70pt tall; Vipps draws
                // it at 44pt, so it is capped a little above that.
                .frame(maxHeight: 56)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Fortsett med Vipps")
    }

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The plan is small print on a phone screen, so a tap opens it
            // full screen where it can be zoomed.
            Button {
                showingMap = true
            } label: {
                Image(TD.Asset.tdBytesLocation)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: TD.Radius.image))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Kart over IFI-kjelleren med A023 markert")
            .accessibilityHint("Åpner kartet i fullskjerm")

            Text("Trykk på kartet for å forstørre.")
                .font(TD.Font.small())
                .foregroundStyle(TD.cardSubtitle)

            Text("Kiosken ligger på TD-kontoret...")
                .font(TD.Font.heading())
                .foregroundStyle(TD.primary)

            Text(
                """
                ...som du finner på A023 i IFI-kjelleren! I tillegg til kiosk \
                finner du også en sofa å deise ned i og en TV å streame noe \
                lættis på.
                """
            )
            .font(TD.Font.body())
            .foregroundStyle(TD.cardTitle)

            Text(
                """
                Kontoret skal være åpent for alle studenter ved IFI, på lik linje \
                med labene. Swipe deg inn med studentkortet og ta deg en kikk!
                """
            )
            .font(TD.Font.body())
            .foregroundStyle(TD.cardTitle)
        }
    }
}

/// The campus plan full screen, zoomable to read the room numbers.
private struct KioskMapViewer: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TDScreenBackground()

            ZoomableImage(name: TD.Asset.tdBytesLocation, maxScale: 2.5)
                .padding(16)
                .accessibilityLabel("Kart over IFI-kjelleren med A023 markert")

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(TD.primary)
                    .frame(width: 34, height: 34)
                    .background(TD.surface, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Lukk")
            .padding(16)
        }
    }
}

/// An image in a `UIScrollView`, for the zooming SwiftUI has no built-in
/// equivalent of: pinch anchored at the fingers, edges that bounce instead
/// of letting the image be dragged away, and double-tap to zoom where tapped.
private struct ZoomableImage: UIViewRepresentable {
    let name: String
    /// The map is a 1x bitmap, already upscaled on a 3x screen at 1×; past
    /// about 2.5× it is too soft to read.
    let maxScale: CGFloat

    func makeUIView(context: Context) -> ZoomingScrollView {
        ZoomingScrollView(image: UIImage(named: name), maxScale: maxScale)
    }

    func updateUIView(_ view: ZoomingScrollView, context: Context) {}
}

private final class ZoomingScrollView: UIScrollView, UIScrollViewDelegate {
    private let imageView = UIImageView()
    private var laidOutSize: CGSize = .zero

    init(image: UIImage?, maxScale: CGFloat) {
        super.init(frame: .zero)
        imageView.image = image
        imageView.layer.cornerRadius = TD.Radius.image
        imageView.clipsToBounds = true
        addSubview(imageView)

        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = maxScale
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        // A new size (rotation, iPad split view) changes what "fits", so the
        // image is refitted at 1× rather than left zoomed against stale bounds.
        if bounds.size != laidOutSize {
            laidOutSize = bounds.size
            zoomScale = 1
            let fitted = fittedImageSize()
            imageView.frame = CGRect(origin: .zero, size: fitted)
            contentSize = fitted
        }
        centreImage()
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { centreImage() }

    /// The image's aspect-fit size within the scroll view at 1×.
    private func fittedImageSize() -> CGSize {
        guard let size = imageView.image?.size, size.width > 0, size.height > 0 else {
            return .zero
        }
        let scale = min(bounds.width / size.width, bounds.height / size.height)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    /// Insets the content so an image smaller than the screen on an axis sits
    /// in the middle of it, rather than in the top-left corner.
    private func centreImage() {
        let horizontal = max(0, (bounds.width - contentSize.width) / 2)
        let vertical = max(0, (bounds.height - contentSize.height) / 2)
        contentInset = UIEdgeInsets(
            top: vertical, left: horizontal, bottom: vertical, right: horizontal)
    }

    @objc private func toggleZoom(_ recognizer: UITapGestureRecognizer) {
        if zoomScale > minimumZoomScale {
            setZoomScale(minimumZoomScale, animated: true)
            return
        }
        let scale = min(2, maximumZoomScale)
        let point = recognizer.location(in: imageView)
        let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
        zoom(
            to: CGRect(
                x: point.x - size.width / 2, y: point.y - size.height / 2,
                width: size.width, height: size.height),
            animated: true)
    }
}

/// Marks the push to the admin-only suggestion list. A dedicated type keeps
/// this destination from colliding with the `Event`/`Job` values other stacks
/// push.
private struct SuggestionsRoute: Hashable {}

// MARK: - Suggestion form

/// The site's "Har du et forslag?" card.
struct SuggestionCard: View {
    @Environment(SessionStore.self) private var session
    @Binding var showingLogin: Bool

    @State private var suggestion = ""
    @State private var isSending = false
    @State private var banner: Banner?
    @FocusState private var isFocused: Bool

    struct Banner: Equatable {
        let text: String
        let isError: Bool
    }

    private var trimmed: String {
        suggestion.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        TDCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Har du et forslag?")
                    .font(TD.Font.heading())
                    .foregroundStyle(TD.primary)

                Text(
                    """
                    Vi er alltid ute etter å ha ta inn varer som treffer flest \
                    mulig informatikkstudenter. Har du en ide til neste innkjøp, \
                    så fyr inn et forslag her!
                    """
                )
                .font(TD.Font.body())
                .foregroundStyle(TD.cardTitle)

                Divider().overlay(TD.inputBorder)

                if session.isSignedIn {
                    form
                } else {
                    signedOut
                }

                if let banner {
                    Label(
                        banner.text,
                        systemImage: banner.isError
                            ? "exclamationmark.triangle.fill"
                            : "checkmark.circle.fill"
                    )
                    .font(TD.Font.subtitle())
                    .foregroundStyle(banner.isError ? TD.error : TD.success)
                }
            }
            .padding(16)
        }
        // A logout while the card is on screen would otherwise leave the
        // previous member's draft and result banner sitting in the form.
        .onChange(of: session.isSignedIn) {
            suggestion = ""
            banner = nil
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Forslag")
                .font(TD.Font.small())
                .foregroundStyle(TD.inactiveLabel)

            TextField("", text: $suggestion, prompt: Text("F.eks. Monster Ultra"))
                .textInputAutocapitalization(.sentences)
                .autocorrectionDisabled()
                .submitLabel(.send)
                .focused($isFocused)
                .onSubmit { send() }
                .font(TD.Font.body())
                .foregroundStyle(TD.primary)
                .padding(10)
                .background(
                    TD.inputBackground,
                    in: RoundedRectangle(cornerRadius: TD.Radius.input)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TD.Radius.input)
                        .strokeBorder(isFocused ? TD.activeLabel : TD.inputBorder, lineWidth: 1)
                )

            Button {
                send()
            } label: {
                if isSending {
                    ProgressView().tint(TD.secondary)
                } else {
                    Text("Send inn")
                }
            }
            .buttonStyle(TDButtonStyle())
            .disabled(isSending || trimmed.isEmpty)
            .opacity(trimmed.isEmpty ? 0.5 : 1)
        }
    }

    private var signedOut: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Logg inn for å sende inn forslag")
                .font(TD.Font.body())
                .foregroundStyle(TD.cardTitle)
            Button("Logg inn") { showingLogin = true }
                .buttonStyle(TDButtonStyle())
        }
    }

    private func send() {
        let product = trimmed
        guard !product.isEmpty, !isSending else { return }

        isFocused = false
        isSending = true
        banner = nil

        Task {
            defer { isSending = false }
            do {
                try await APIClient.shared.suggestProduct(product)
                suggestion = ""
                banner = Banner(text: "Forslag ble sendt inn", isError: false)
            } catch {
                banner = Banner(
                    text: (error as? APIError)?.errorDescription
                        ?? "En ukjent feil skjedde",
                    isError: true
                )
            }
        }
    }
}

#Preview {
    TDBytesView()
        .environment(SessionStore())
}
