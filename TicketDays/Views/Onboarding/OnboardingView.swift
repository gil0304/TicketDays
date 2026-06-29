import SwiftUI

struct OnboardingView: View {
    @Binding var hasSeenOnboarding: Bool
    @State private var page = 0

    private let pages = [
        OnboardingPage(symbol: "ticket.fill", title: "予定をチケットに変える", message: "カレンダーの予定を、当日が楽しみになる一枚に変換します。"),
        OnboardingPage(symbol: "calendar.badge.clock", title: "Googleカレンダーから自動生成", message: "読み取り専用で予定を取得し、タイトルや場所から種類を判定します。"),
        OnboardingPage(symbol: "hand.draw.fill", title: "時間になったらチケットを切る", message: "通知から開いて、横スワイプで入場するように半券を切れます。"),
        OnboardingPage(symbol: "books.vertical.fill", title: "半券として思い出を保存", message: "使ったチケットは年月別のチケット帳に残ります。"),
        OnboardingPage(symbol: "person.crop.circle.badge.checkmark", title: "Googleでログイン", message: "予定の作成・編集・削除は行いません。チケット作成に必要な読み取りだけ使います。")
    ]

    var body: some View {
        VStack(spacing: 24) {
            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, onboardingPage in
                    VStack(spacing: 26) {
                        Image(systemName: onboardingPage.symbol)
                            .font(.system(size: 72, weight: .semibold))
                            .foregroundStyle(Color(red: 0.08, green: 0.34, blue: 0.55))
                            .frame(width: 132, height: 132)
                            .background(Color(red: 0.91, green: 0.96, blue: 0.98))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        VStack(spacing: 12) {
                            Text(onboardingPage.title)
                                .font(.largeTitle.weight(.black))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.75)

                            Text(onboardingPage.message)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                                .padding(.horizontal, 18)
                        }
                    }
                    .tag(index)
                    .padding(.horizontal, 28)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            Button {
                if page < pages.count - 1 {
                    withAnimation(.snappy) {
                        page += 1
                    }
                } else {
                    hasSeenOnboarding = true
                }
            } label: {
                Label(page == pages.count - 1 ? "ログインへ進む" : "次へ", systemImage: page == pages.count - 1 ? "arrow.right.circle.fill" : "arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: TicketDaysTheme.blue))
            .padding(.horizontal, 28)
            .padding(.bottom, 22)
        }
        .background(TicketDaysTheme.paper)
    }
}

private struct OnboardingPage {
    let symbol: String
    let title: String
    let message: String
}
