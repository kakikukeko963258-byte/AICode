import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ReactionListView()
                .tabItem { Label("一覧", systemImage: "list.bullet.rectangle") }
            QuizHomeView()
                .tabItem { Label("クイズ", systemImage: "questionmark.circle.fill") }
        }
        .tint(.teal)
    }
}

// MARK: - Star button
struct StarButton: View {
    let id: String
    @EnvironmentObject var stars: StarStore
    var body: some View {
        Button { stars.toggle(id) } label: {
            Image(systemName: stars.contains(id) ? "star.fill" : "star")
                .foregroundStyle(stars.contains(id) ? .yellow : .secondary)
                .font(.title3)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - List
struct ReactionListView: View {
    @EnvironmentObject var stars: StarStore
    @State private var starredOnly = false
    @State private var search = ""
    var filtered: [Reaction] {
        Reactions.all.filter { r in
            (!starredOnly || stars.contains(r.id)) &&
            (search.isEmpty || r.agent.contains(search) || r.name.contains(search) || r.note.contains(search) || r.product.contains(search))
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 22, pinnedViews: []) {
                    Toggle(isOn: $starredOnly) {
                        Label("★だけ表示", systemImage: "star.fill").foregroundStyle(.orange)
                    }
                    .padding().liquidGlassCard()
                    ForEach([AgentKind.oxidant, AgentKind.reductant], id: \.self) { kind in
                        let items = filtered.filter { $0.kind == kind }
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(kind == .oxidant ? "酸化剤（e⁻を受け取る）" : "還元剤（e⁻を放出する）")
                                    .font(.title3.bold()).padding(.horizontal, 4)
                                ForEach(items) { r in
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack(alignment: .top) {
                                            Text(r.name).font(.subheadline.weight(.semibold))
                                            Text(kind.rawValue).font(.caption.bold())
                                                .padding(.horizontal, 8).padding(.vertical, 4)
                                                .background(kind == .oxidant ? Color.blue.opacity(0.18) : Color.orange.opacity(0.20), in: Capsule())
                                            Spacer()
                                            StarButton(id: r.id)
                                        }
                                        HStack(alignment: .center, spacing: 8) {
                                            ChemText(markup: r.agentLabel, size: 22, weight: .bold)
                                                .frame(maxWidth: .infinity, alignment: .center)
                                                .multilineTextAlignment(.center)
                                            Image(systemName: "arrow.right")
                                                .font(.title3.bold()).foregroundStyle(.teal)
                                            ChemText(markup: r.product, size: 22, weight: .bold)
                                                .frame(maxWidth: .infinity, alignment: .center)
                                                .multilineTextAlignment(.center)
                                        }
                                        Divider()
                                        ChemText(markup: r.equation, size: 15)
                                            .foregroundStyle(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding().liquidGlassCard()
                                }
                            }
                        }
                    }
                    if filtered.isEmpty {
                        ContentUnavailableView("該当なし", systemImage: "star.slash", description: Text(starredOnly ? "★をつけた項目がまだありません。一覧で★を押してね。" : "検索条件に合う項目がありません。"))
                            .padding(.top, 40)
                    }
                }
                .padding()
            }
            .background(LinearGradient(colors: [.teal.opacity(0.14), .blue.opacity(0.10), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
            .navigationTitle("半反応式 一覧")
            .searchable(text: $search, prompt: "物質名で検索")
        }
    }
}

// MARK: - Quiz home
enum QuizMode: String, CaseIterable, Identifiable {
    case typeJudge, product, equation, agentFromEquation, nameToAgent
    var id: String { rawValue }
    var title: String {
        switch self {
        case .typeJudge: return "酸化剤か還元剤か"
        case .product: return "生成物を答える"
        case .equation: return "式を4択で答える"
        case .agentFromEquation: return "式から物質を答える"
        case .nameToAgent: return "名称から物質を答える"
        }
    }
    var subtitle: String {
        switch self {
        case .typeJudge: return "物質を見て、酸化剤／還元剤を当てる（2択）"
        case .product: return "物質から生成物を4択で当てる"
        case .equation: return "物質と生成物から、正しい半反応式を4択で選ぶ"
        case .agentFromEquation: return "半反応式を見て、その酸化剤／還元剤がどれか4択で当てる"
        case .nameToAgent: return "名称（過酸化水素など）を見て、その物質の化学式を4択で当てる"
        }
    }
    var icon: String {
        switch self {
        case .typeJudge: return "arrow.left.arrow.right.circle.fill"
        case .product: return "flask.fill"
        case .equation: return "function"
        case .agentFromEquation: return "doc.text.magnifyingglass"
        case .nameToAgent: return "tag.fill"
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
                    Toggle(isOn: $starredOnly) {
                        Label("★だけ出題する", systemImage: "star.fill").foregroundStyle(.orange)
                    }.padding().liquidGlassCard()
                    if starredOnly && stars.starred.isEmpty {
                        Text("★がまだありません。一覧タブで覚えたい項目に★をつけてください。")
                            .font(.subheadline).foregroundStyle(.secondary).padding()
                    }
                    ForEach(QuizMode.allCases) { mode in
                        NavigationLink {
                            QuizView(mode: mode, starredOnly: starredOnly)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: mode.icon).font(.largeTitle).foregroundStyle(.teal)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title).font(.headline).foregroundStyle(.primary)
                                    Text(mode.subtitle).font(.subheadline).foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }.padding().liquidGlassCard()
                        }.buttonStyle(.plain)
                    }
                    Text("全24項目（酸化剤12・還元剤12）からランダム出題。正解すると自動で次へ進みます。")
                        .font(.caption).foregroundStyle(.secondary).padding(.top, 6)
                }.padding()
            }
            .background(LinearGradient(colors: [.teal.opacity(0.14), .indigo.opacity(0.10), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
            .navigationTitle("クイズ")
        }
    }
}

// MARK: - Quiz engine
struct QuizQuestion {
    let reaction: Reaction
    let choices: [String] // markup strings, or kind rawValues for typeJudge
    let correct: String
}

struct QuizView: View {
    let mode: QuizMode
    let starredOnly: Bool
    @EnvironmentObject var stars: StarStore
    @State private var question: QuizQuestion?
    @State private var selected: String? = nil
    @State private var score = 0
    @State private var total = 0
    @State private var streak = 0

    var pool: [Reaction] {
        let base = starredOnly ? Reactions.all.filter { stars.contains($0.id) } : Reactions.all
        return base.isEmpty ? Reactions.all : base
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Text("スコア \(score) / \(total)").font(.headline)
                    Spacer()
                    if streak >= 2 { Text("🔥 \(streak)連続正解").font(.subheadline.bold()).foregroundStyle(.orange) }
                    StarButton(id: question?.reaction.id ?? "")
                        .opacity(question == nil ? 0 : 1)
                }.padding().liquidGlassCard()

                if let q = question {
                    VStack(spacing: 12) {
                        Text(promptTitle).font(.subheadline).foregroundStyle(.secondary)
                        promptView(q)
                    }.padding().liquidGlassCard().frame(maxWidth: .infinity)

                    VStack(spacing: 10) {
                        ForEach(q.choices, id: \.self) { choice in
                            Button { answer(choice, q) } label: {
                                HStack {
                                    choiceView(choice)
                                    Spacer()
                                    if selected == choice {
                                        Image(systemName: choice == q.correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                                            .foregroundStyle(choice == q.correct ? .green : .red)
                                    }
                                }
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(backgroundFor(choice, q), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.25)))
                            }.buttonStyle(.plain).disabled(selected != nil)
                        }
                    }
                    if selected != nil {
                        VStack(spacing: 8) {
                            Text(selected == q.correct ? "正解！ 🎉" : "不正解… 正解は下の式を確認")
                                .font(.headline).foregroundStyle(selected == q.correct ? .green : .red)
                            Text(q.reaction.name).font(.subheadline.weight(.semibold))
                            HStack(spacing: 6) {
                                ChemText(markup: q.reaction.agentLabel, size: 15, weight: .bold)
                                Text("→").foregroundStyle(.secondary)
                                ChemText(markup: q.reaction.product, size: 15)
                                Text("（\(q.reaction.kind.rawValue)）").font(.caption).foregroundStyle(.secondary)
                            }
                            ChemText(markup: q.reaction.equation, size: 14).foregroundStyle(.secondary)
                            Button("次の問題へ") { next() }
                                .buttonStyle(.borderedProminent).tint(.teal).padding(.top, 4)
                        }.padding().liquidGlassCard()
                    }
                } else {
                    Text("問題を準備できませんでした").foregroundStyle(.secondary)
                }
            }.padding()
        }
        .background(LinearGradient(colors: [.teal.opacity(0.12), .clear], startPoint: .top, endPoint: .bottom))
        .navigationTitle(mode.title).navigationBarTitleDisplayMode(.inline)
        .onAppear { if question == nil { next() } }
    }

    var promptTitle: String {
        switch mode {
        case .typeJudge: return "この物質は酸化剤？還元剤？"
        case .product: return "この物質の生成物は？"
        case .equation: return "正しい半反応式はどれ？"
        case .agentFromEquation: return "この式で、酸化剤／還元剤として働く物質は？"
        case .nameToAgent: return "この名称の物質はどれ？"
        }
    }
    @ViewBuilder func promptView(_ q: QuizQuestion) -> some View {
        switch mode {
        case .typeJudge, .product:
            ChemText(markup: q.reaction.agentLabel, size: 30, weight: .bold)
        case .equation:
            HStack(spacing: 8) {
                ChemText(markup: q.reaction.agentLabel, size: 22, weight: .bold)
                Text("→").font(.title3).foregroundStyle(.secondary)
                ChemText(markup: q.reaction.product, size: 22, weight: .bold)
            }
        case .agentFromEquation:
            ChemText(markup: q.reaction.equation, size: 19, weight: .semibold)
                .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
        case .nameToAgent:
            VStack(spacing: 6) {
                Text(q.reaction.name).font(.system(size: 26, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text("（\(q.reaction.kind.rawValue)）").font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
    @ViewBuilder func choiceView(_ choice: String) -> some View {
        if mode == .typeJudge {
            Text(choice).font(.title3.bold())
        } else {
            ChemText(markup: choice, size: mode == .equation ? 14 : 18, weight: .semibold)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    func backgroundFor(_ choice: String, _ q: QuizQuestion) -> Color {
        guard let s = selected else { return Color.primary.opacity(0.06) }
        if choice == q.correct { return Color.green.opacity(0.22) }
        if choice == s { return Color.red.opacity(0.20) }
        return Color.primary.opacity(0.05)
    }
    func answer(_ choice: String, _ q: QuizQuestion) {
        selected = choice; total += 1
        if choice == q.correct { score += 1; streak += 1 } else { streak = 0 }
    }
    func next() {
        selected = nil
        guard let r = pool.randomElement() else { return }
        let q: QuizQuestion
        switch mode {
        case .typeJudge:
            q = QuizQuestion(reaction: r, choices: ["酸化剤", "還元剤"], correct: r.kind.rawValue)
        case .product:
            let cs = makeChoices(correct: r.product, key: \.product, from: r)
            q = QuizQuestion(reaction: r, choices: cs, correct: r.product)
        case .equation:
            let cs = makeChoices(correct: r.equation, key: \.equation, from: r)
            q = QuizQuestion(reaction: r, choices: cs, correct: r.equation)
        case .agentFromEquation, .nameToAgent:
            // agentLabel is unique enough except duplicates: use agent+note as choice string; distractors exclude same agent string
            let cs = makeChoices(correct: r.agentLabel, key: \.agentLabel, from: r)
            q = QuizQuestion(reaction: r, choices: cs, correct: r.agentLabel)
        }
        question = q
    }
    func makeChoices(correct: String, key: KeyPath<Reaction, String>, from r: Reaction) -> [String] {
        var candidates = Reactions.all.map { $0[keyPath: key] }.filter { $0 != correct }
        candidates = Array(Set(candidates)).shuffled()
        return ([correct] + Array(candidates.prefix(3))).shuffled()
    }
}
