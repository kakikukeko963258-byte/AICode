import SwiftUI

enum VerbGroup: String, CaseIterable, Identifiable {
    case toOnly = "① to不定詞だけ（これから動詞）"
    case gerundOnly = "② 動名詞だけ（リアリティ動詞）"
    case bothDiff = "③ to／-ingで意味が変わる"
    case idiom = "④ 動名詞を伴う重要表現（熟語）"
    var id: String { rawValue }
    var short: String {
        switch self {
        case .toOnly: return "toだけ"
        case .gerundOnly: return "-ingだけ"
        case .bothDiff: return "両方・意味違い"
        case .idiom: return "熟語 -ing"
        }
    }
    var color: Color {
        switch self {
        case .toOnly: return .blue
        case .gerundOnly: return .orange
        case .bothDiff: return .purple
        case .idiom: return .teal
        }
    }
    var initialsTitle: String {
        switch self {
        case .toOnly: return "ADE  WW  HPP  ORMM"
        case .gerundOnly: return "ADCE  IFGS  ASPM  +E"
        case .bothDiff: return "R  T  R  F"
        case .idiom: return "形で覚える（下の分類）"
        }
    }
    var memoNote: String {
        switch self {
        case .toOnly: return "頭文字を順に：A D E W W H P P O R M M\n「これから〜する」イメージの動詞だけが to を取る。"
        case .gerundOnly: return "頭文字を順に：A D C E I F G S A S P M ＋ escape（E）\n具体的な状況を思い浮かべる「リアリティ」動詞だけが -ing を取る。escape は手書き追加分。"
        case .bothDiff: return "頭文字：R T R F\nto＝これからのこと、-ing＝実際にしたこと。"
        case .idiom: return "熟語は頭文字より「形」で分類：\n・to -ing型：look forward to / be used to / When it comes to\n・no型：It is no use / There is no\n・気持ち型：feel like / How about / be worth\n・残り：cannot help / need・want / prevent ... from"
        }
    }
}

struct VerbEntry: Identifiable, Hashable {
    let id: String
    let group: VerbGroup
    let word: String
    let meaning: String
    let example: String
    let exampleJP: String
    let note: String
    var initial: String { String(word.uppercased().first ?? "?") }
}

enum VerbData {
    static let all: [VerbEntry] = [
        .init(id:"t01", group:.toOnly, word:"agree", meaning:"同意する", example:"I agree to help him.", exampleJP:"私は彼を手伝うことに同意する", note:""),
        .init(id:"t02", group:.toOnly, word:"decide", meaning:"決める", example:"I decided to study abroad.", exampleJP:"私は留学することに決めた", note:""),
        .init(id:"t03", group:.toOnly, word:"expect", meaning:"予期する", example:"I expect to finish early.", exampleJP:"早く終わると予期している", note:""),
        .init(id:"t04", group:.toOnly, word:"want", meaning:"したい", example:"I want to go home.", exampleJP:"家に帰りたい", note:""),
        .init(id:"t05", group:.toOnly, word:"wish", meaning:"したい", example:"I wish to see you again.", exampleJP:"またあなたにお会いしたい", note:""),
        .init(id:"t06", group:.toOnly, word:"hope", meaning:"望む", example:"I hope to see you again.", exampleJP:"またお目にかかりたく存じます（本）", note:""),
        .init(id:"t07", group:.toOnly, word:"promise", meaning:"約束する", example:"I promise not to tell a lie.", exampleJP:"私はうそをつかないと約束します（本）", note:""),
        .init(id:"t08", group:.toOnly, word:"plan", meaning:"計画する", example:"We plan to travel in June.", exampleJP:"私たちは6月に旅行する計画だ", note:""),
        .init(id:"t09", group:.toOnly, word:"offer", meaning:"申し出る", example:"He offered to help me.", exampleJP:"彼は手伝うと申し出た", note:""),
        .init(id:"t10", group:.toOnly, word:"refuse", meaning:"拒否する", example:"She refused to answer.", exampleJP:"彼女は答えるのを拒否した", note:""),
        .init(id:"t11", group:.toOnly, word:"mean", meaning:"本気で～するつもり", example:"I mean to finish it today.", exampleJP:"今日中に本気で終わらせるつもりだ", note:""),
        .init(id:"t12", group:.toOnly, word:"manage", meaning:"なんとか～する", example:"He managed to open the door.", exampleJP:"彼はなんとかドアを開けた", note:""),
        .init(id:"g01", group:.gerundOnly, word:"admit", meaning:"認める", example:"He admitted stealing the money.", exampleJP:"彼はお金を盗んだことを認めた", note:""),
        .init(id:"g02", group:.gerundOnly, word:"deny", meaning:"否認する", example:"He denied stealing the money.", exampleJP:"彼はお金を盗んだことを否認した", note:""),
        .init(id:"g03", group:.gerundOnly, word:"consider", meaning:"よく考える", example:"We considered moving to Osaka.", exampleJP:"大阪へ引っ越すことをよく考えた", note:""),
        .init(id:"g04", group:.gerundOnly, word:"enjoy", meaning:"楽しむ", example:"I enjoyed swimming in the sea.", exampleJP:"海で泳ぐのを楽しんだ", note:""),
        .init(id:"g05", group:.gerundOnly, word:"imagine", meaning:"想像する", example:"Imagine living in space.", exampleJP:"宇宙で暮らすことを想像してごらん", note:""),
        .init(id:"g06", group:.gerundOnly, word:"finish", meaning:"終える", example:"Finish reading this book.", exampleJP:"この本を読み終えなさい", note:""),
        .init(id:"g07", group:.gerundOnly, word:"give up", meaning:"あきらめる", example:"Don't give up trying.", exampleJP:"挑戦するのをあきらめるな", note:""),
        .init(id:"g08", group:.gerundOnly, word:"stop", meaning:"やめる", example:"Just stop calling me.", exampleJP:"とにかく私に電話するのをやめてよ（本）", note:""),
        .init(id:"g09", group:.gerundOnly, word:"avoid", meaning:"避ける", example:"Avoid making the same mistake.", exampleJP:"同じミスをするのは避けなさい", note:""),
        .init(id:"g10", group:.gerundOnly, word:"suggest", meaning:"提案する", example:"I suggest waiting a little.", exampleJP:"少し待つことを提案します", note:""),
        .init(id:"g11", group:.gerundOnly, word:"practice", meaning:"練習する", example:"Practice speaking English daily.", exampleJP:"毎日英語を話す練習をしなさい", note:""),
        .init(id:"g12", group:.gerundOnly, word:"mind", meaning:"気にする（嫌だと思う）", example:"Would you mind opening the window?", exampleJP:"窓を開けていただけますか（本）", note:"mind -ing の直訳は「～するのは嫌ですか」"),
        .init(id:"g13", group:.gerundOnly, word:"escape", meaning:"逃れる・免れる", example:"He escaped being caught.", exampleJP:"彼は捕まるのを免れた", note:"★手書き追加分。escape -ing で使う"),
        .init(id:"b01", group:.bothDiff, word:"remember", meaning:"覚えている", example:"Remember to lock the door. / I remember meeting her at a party.", exampleJP:"外出時は鍵をかけるのを忘れずに ／ 彼女とパーティーで会ったことを覚えている（本）", note:"to＝これからすることを覚えている（忘れずに～する）／ -ing＝したことを覚えている"),
        .init(id:"b02", group:.bothDiff, word:"try", meaning:"試みる", example:"He tried to carry the box, but he couldn't. / He tried carrying the box, and he got very tired.", exampleJP:"運ぼうとしたができなかった ／ 運んでみて、とても疲れた（本）", note:"to＝～しようとした（実際はまだ）／ -ing＝（実際に）やってみた"),
        .init(id:"b03", group:.bothDiff, word:"regret", meaning:"残念に思う", example:"I regret to say that the concert was canceled.", exampleJP:"残念ながらコンサートの中止をお知らせしなければなりません（本）", note:"to＝残念ながら～する（これから伝える）／ -ing＝～したことを後悔する"),
        .init(id:"b04", group:.bothDiff, word:"forget", meaning:"忘れる", example:"Don't forget to lock the door. / I forgot meeting him.", exampleJP:"ドアに鍵をかけるのを忘れるな ／ 彼に会ったことを忘れていた", note:"to＝これからすることを忘れる／ -ing＝したことを忘れる"),
        .init(id:"i01", group:.idiom, word:"look forward to -ing", meaning:"～を楽しみにしている", example:"I'm looking forward to seeing you next month.", exampleJP:"来月あなたと会うのを楽しみにしています（本）", note:"to は前置詞なので後ろは -ing"),
        .init(id:"i02", group:.idiom, word:"be used to -ing", meaning:"～することに慣れている", example:"My mom is used to getting up early.", exampleJP:"私の母は早起きすることに慣れている（本）", note:"be accustomed to -ing も同じ。used to + 原形（昔～した）と区別"),
        .init(id:"i03", group:.idiom, word:"cannot help -ing", meaning:"～せずにはいられない", example:"I can't help laughing at his jokes.", exampleJP:"私は彼の冗談に笑わずにはいられない（本）", note:"= cannot (help) but + 動詞の原形"),
        .init(id:"i04", group:.idiom, word:"need / want -ing", meaning:"～する必要がある（受動の意味）", example:"My computer needs fixing.", exampleJP:"私のコンピューターは修理される必要がある（本）", note:"needs to be fixed とも言える。-ing でも受動の意味"),
        .init(id:"i05", group:.idiom, word:"It is no use -ing", meaning:"～してもむだだ", example:"It's no use regretting your decision.", exampleJP:"自分の決定を後悔してもむだだ（本）", note:"no use は「役に立たない」"),
        .init(id:"i06", group:.idiom, word:"There is no -ing", meaning:"～することはできない", example:"There is no telling who will win the gold medal.", exampleJP:"誰が金メダルをとるかは予測できない（本）", note:""),
        .init(id:"i07", group:.idiom, word:"feel like -ing", meaning:"～したい気がする", example:"I don't feel like watching a movie tonight.", exampleJP:"今夜は映画を見る気にならない（本）", note:""),
        .init(id:"i08", group:.idiom, word:"How about -ing?", meaning:"～はいかがですか", example:"How about having Thai food for lunch?", exampleJP:"昼食にタイ料理を食べるのはどう？（本）", note:"提案を行うフレーズ"),
        .init(id:"i09", group:.idiom, word:"be worth -ing", meaning:"～する価値がある", example:"Her new book is worth reading.", exampleJP:"彼女の新刊は読む価値があるよ（本）", note:""),
        .init(id:"i10", group:.idiom, word:"prevent ... from -ing", meaning:"～が…するのを防ぐ・妨げる", example:"A bad cold prevented her from going to the concert.", exampleJP:"ひどい風邪のせいで彼女はコンサートに行けなかった（本）", note:"keep / stop ... from -ing も同じ形"),
        .init(id:"i11", group:.idiom, word:"When it comes to -ing", meaning:"～するということになると", example:"When it comes to teaching English, he is a professional.", exampleJP:"英語を教えることに関して、彼はプロだ（本）", note:"to は前置詞なので後ろは -ing"),
    ]
    static func entries(_ g: VerbGroup) -> [VerbEntry] { all.filter { $0.group == g } }
}

final class StarStore: ObservableObject {
    @Published var starred: Set<String> {
        didSet { UserDefaults.standard.set(Array(starred), forKey: "vpStarred") }
    }
    init() { starred = Set(UserDefaults.standard.stringArray(forKey: "vpStarred") ?? []) }
    func toggle(_ id: String) { if starred.contains(id) { starred.remove(id) } else { starred.insert(id) } }
    func contains(_ id: String) -> Bool { starred.contains(id) }
}

extension View {
    @ViewBuilder func cardStyle(corner: CGFloat = 20) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        }
    }
}
