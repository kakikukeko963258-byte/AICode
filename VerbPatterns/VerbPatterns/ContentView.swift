import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ListView().tabItem { Label("一覧", systemImage: "list.bullet.rectangle") }
            InitialsView().tabItem { Label("頭文字", systemImage: "textformat.abc") }
            QuizHomeView().tabItem { Label("クイズ", systemImage: "questionmark.circle.fill") }
        }.tint(.indigo)
    }
}

struct StarButton: View {
    let id: String
    @EnvironmentObject var stars: StarStore
    var body: some View {
        Button { stars.toggle(id) } label: {
            Image(systemName: stars.contains(id) ? "star.fill" : "star")
                .foregroundStyle(stars.contains(id) ? .yellow : .secondary).font(.title3)
        }.buttonStyle(.plain)
    }
}

struct EntryCard: View {
    let e: VerbEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top) {
                Text(e.initial).font(.title2.bold()).foregroundStyle(.white)
                    .frame(width: 38, height: 38).background(e.group.color, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.word).font(.title3.bold())
                    Text(e.meaning).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                StarButton(id: e.id)
            }
            Text(e.example).font(.body.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            Text(e.exampleJP).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if !e.note.isEmpty { Text(e.note).font(.caption).foregroundStyle(e.group.color).fixedSize(horizontal: false, vertical: true) }
        }.padding().cardStyle()
    }
}

struct ListView: View {
    @EnvironmentObject var stars: StarStore
    @State private var starredOnly = false
    @State private var search = ""
    var filtered: [VerbEntry] {
        VerbData.all.filter { e in
            (!starredOnly || stars.contains(e.id)) &&
            (search.isEmpty || e.word.lowercased().contains(search.lowercased()) || e.meaning.contains(search) || e.example.lowercased().contains(search.lowercased()))
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 20) {
                    Toggle(isOn: $starredOnly) { Label("★だけ表示", systemImage: "star.fill").foregroundStyle(.orange) }
                        .padding().cardStyle()
                    ForEach(VerbGroup.allCases) { g in
                        let items = filtered.filter { $0.group == g }
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(g.rawValue).font(.headline).foregroundStyle(g.color)
                                Text("頭文字：\(g.initialsTitle)").font(.subheadline.bold())
                                ForEach(items) { EntryCard(e: $0) }
                            }
                        }
                    }
                    if filtered.isEmpty { ContentUnavailableView("該当なし", systemImage: "magnifyingglass", description: Text("検索条件に合う項目がありません。")).padding(.top, 40) }
                }.padding()
            }
            .background(LinearGradient(colors: [.indigo.opacity(0.12), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
            .navigationTitle("動詞パターン 一覧")
            .searchable(text: $search, prompt: "単語・意味で検索")
        }
    }
}

struct InitialsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text("上と下は頭文字の順番で覚える。タップで単語を確認できます。")
                        .font(.subheadline).foregroundStyle(.secondary)
                    ForEach(VerbGroup.allCases) { g in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(g.rawValue).font(.headline).foregroundStyle(g.color)
                            Text(g.initialsTitle).font(.system(size: 26, weight: .black, design: .rounded)).foregroundStyle(g.color)
                            Text(g.memoNote).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                            Divider()
                            ForEach(Array(VerbData.entries(g).indices), id: \.self) { idx in
                                let e = VerbData.entries(g)[idx]
                                HStack(spacing: 12) {
                                    Text("\(idx + 1)").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 22)
                                    Text(e.initial).font(.title3.weight(.black)).foregroundStyle(.white)
                                        .frame(width: 34, height: 34).background(g.color, in: RoundedRectangle(cornerRadius: 9))
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(e.word).font(.body.bold())
                                        Text(e.meaning).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                StarButton(id: e.id)
                                }
                            }
                        }.padding().cardStyle()
                    }
                }.padding()
            }
            .background(LinearGradient(colors: [.indigo.opacity(0.12), .clear], startPoint: .top, endPoint: .bottom))
            .navigationTitle("頭文字で暗記")
        }
    }
}

enum QuizMode: String, CaseIterable, Identifiable {
    case judge, meaningToWord, wordToMeaning, initialsGerund
    var id: String { rawValue }
    var title: String {
        switch self {
        case .judge: return "to か -ing か"
        case .meaningToWord: return "意味 → 単語・熟語"
        case .wordToMeaning: return "単語・熟語 → 意味"
        case .initialsGerund: return "頭文字から推測（-ingだけ）"
        }
    }
    var subtitle: String {
        switch self {
        case .judge: return "①②③の動詞を見て、toだけ／-ingだけ／両方・意味違い を当てる（3択）"
        case .meaningToWord: return "日本語の意味から、正しい単語・熟語を4択で当てる（全40問プール）"
        case .wordToMeaning: return "単語・熟語から、正しい意味を4択で当てる（全40問プール）"
        case .initialsGerund: return "② -ingだけ13語の頭文字の並び（ADCE IFGS ASPM +E）で「？」の位置に入る単語を、意味ヒントから4択で当てる"
        }
    }
    var icon: String {
        switch self {
        case .judge: return "arrow.left.arrow.right.circle.fill"
        case .meaningToWord: return "character.book.closed.fill"
        case .wordToMeaning: return "text.book.closed.fill"
        case .initialsGerund: return "textformat.abc"
        }
    }
}

struct QuizHomeView: View {
    @EnvironmentObject var stars: StarStore
    @State private var starredOnly = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Toggle(isOn: $starredOnly) { Label("★だけ出題する", systemImage: "star.fill").foregroundStyle(.orange) }.padding().cardStyle()
                    ForEach(QuizMode.allCases) { mode in
                        NavigationLink { QuizView(mode: mode, starredOnly: starredOnly) } label: {
                            HStack(spacing: 14) {
                                Image(systemName: mode.icon).font(.largeTitle).foregroundStyle(.indigo)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title).font(.headline).foregroundStyle(.primary)
                                    Text(mode.subtitle).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }.padding().cardStyle()
                        }.buttonStyle(.plain)
                    }
                    Text("全40項目：① toだけ12 ② -ingだけ13（escape含む） ③ 意味違い4 ④ 熟語11")
                        .font(.caption).foregroundStyle(.secondary).padding(.top, 4)
                }.padding()
            }
            .background(LinearGradient(colors: [.indigo.opacity(0.12), .clear], startPoint: .top, endPoint: .bottom))
            .navigationTitle("クイズ")
        }
    }
}

struct QuizView: View {
    let mode: QuizMode
    let starredOnly: Bool
    @EnvironmentObject var stars: StarStore
    @State private var entry: VerbEntry?
    @State private var choices: [String] = []
    @State private var correct: String = ""
    @State private var selected: String? = nil
    @State private var score = 0; @State private var total = 0; @State private var streak = 0

    var pool: [VerbEntry] {
        var base = (mode == .judge) ? VerbData.all.filter { $0.group != .idiom } : VerbData.all
        if mode == .initialsGerund { base = VerbData.entries(.gerundOnly) }
        if starredOnly { let s = base.filter { stars.contains($0.id) }; if !s.isEmpty { base = s } }
        return base
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Text("スコア \(score) / \(total)").font(.headline)
                    Spacer()
                    if streak >= 2 { Text("🔥 \(streak)連続正解").font(.subheadline.bold()).foregroundStyle(.orange) }
                    if let e = entry { StarButton(id: e.id) }
                }.padding().cardStyle()
                if let e = entry {
                    VStack(spacing: 10) {
                        Text(promptTitle).font(.subheadline).foregroundStyle(.secondary)
                        Text(promptText(e)).font(.system(size: mode == .meaningToWord ? 24 : (mode == .initialsGerund ? 20 : 28), weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        Text(e.group.short).font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 4)
                            .background(e.group.color.opacity(0.18), in: Capsule())
                            .opacity((mode == .judge || mode == .initialsGerund) ? 0 : 1)
                    }.padding().cardStyle().frame(maxWidth: .infinity)
                    VStack(spacing: 10) {
                        ForEach(choices, id: \.self) { c in
                            Button { answer(c) } label: {
                                HStack {
                                    Text(c).font(.body.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                                    Spacer()
                                    if selected == c { Image(systemName: c == correct ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(c == correct ? .green : .red) }
                                }.padding().frame(maxWidth: .infinity, alignment: .leading)
                                .background(bg(c), in: RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.25)))
                            }.buttonStyle(.plain).disabled(selected != nil)
                        }
                    }
                    if selected != nil {
                        VStack(spacing: 8) {
                            Text(selected == correct ? "正解！ 🎉" : "不正解…").font(.headline).foregroundStyle(selected == correct ? .green : .red)
                            EntryCard(e: e)
                            Button("次の問題へ") { next() }.buttonStyle(.borderedProminent).tint(.indigo)
                        }
                    }
                }
            }.padding()
        }
        .background(LinearGradient(colors: [.indigo.opacity(0.10), .clear], startPoint: .top, endPoint: .bottom))
        .navigationTitle(mode.title).navigationBarTitleDisplayMode(.inline)
        .onAppear { if entry == nil { next() } }
    }
    var promptTitle: String {
        switch mode {
        case .judge: return "この動詞が取るのは？"
        case .meaningToWord: return "この意味の単語・熟語は？"
        case .wordToMeaning: return "この単語・熟語の意味は？"
        case .initialsGerund: return "頭文字の並びで「？」に入るのは？（意味ヒントつき）"
        }
    }
    func promptText(_ e: VerbEntry) -> String {
        switch mode {
        case .meaningToWord: return e.meaning
        case .initialsGerund:
            let seq = VerbData.entries(.gerundOnly)
            let letters = seq.map { $0.id == e.id ? "？" : $0.initial }
            return letters.joined(separator: " ") + "\n意味：\(e.meaning)"
        default: return e.word
        }
    }
    func bg(_ c: String) -> Color {
        guard let s = selected else { return Color.primary.opacity(0.06) }
        if c == correct { return .green.opacity(0.22) }
        if c == s { return .red.opacity(0.20) }
        return Color.primary.opacity(0.05)
    }
    func answer(_ c: String) { selected = c; total += 1; if c == correct { score += 1; streak += 1 } else { streak = 0 } }
    func next() {
        selected = nil
        guard let e = pool.randomElement() else { return }
        entry = e
        switch mode {
        case .judge:
            correct = e.group.short; choices = ["toだけ", "-ingだけ", "両方・意味違い"]
        case .meaningToWord:
            correct = e.word; choices = makeChoices(correct: e.word, key: \.word)
        case .wordToMeaning:
            correct = e.meaning; choices = makeChoices(correct: e.meaning, key: \.meaning, groupOnly: e.group)
        case .initialsGerund:
            correct = e.word; choices = makeChoices(correct: e.word, key: \.word, groupOnly: .gerundOnly)
        }
    }
    func makeChoices(correct: String, key: KeyPath<VerbEntry, String>, groupOnly: VerbGroup? = nil) -> [String] {
        // For word->meaning, distractors from same group first (meanings are similar within group), then others
        var src = VerbData.all
        if let g = groupOnly { let same = src.filter { $0.group == g }.map { $0[keyPath: key] }; if Set(same).count >= 4 { src = src.filter { $0.group == g } } }
        var cand = Array(Set(src.map { $0[keyPath: key] }.filter { $0 != correct })).shuffled()
        if cand.count < 3 { cand += Array(Set(VerbData.all.map { $0[keyPath: key] }.filter { $0 != correct && !cand.contains($0) })).shuffled() }
        return ([correct] + Array(cand.prefix(3))).shuffled()
    }
}
