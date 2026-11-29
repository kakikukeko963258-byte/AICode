import SwiftUI

enum AgentKind: String, Codable { case oxidant = "酸化剤"; case reductant = "還元剤" }

struct Reaction: Identifiable, Hashable {
    let id: String
    let kind: AgentKind
    let agent: String      // chem markup
    let name: String       // Japanese name, e.g. 過酸化水素
    let note: String       // "", "酸性" etc
    let product: String    // chem markup
    let equation: String   // chem markup with " -> "
    var agentLabel: String { note.isEmpty ? agent : "\(agent)（\(note)）" }
}

enum Reactions {
    static let all: [Reaction] = [
        // 酸化剤 (半反応式: e- を受け取る)
        .init(id:"ox01", kind:.oxidant, agent:"Cl_2", name:"塩素", note:"", product:"2Cl^-", equation:"Cl_2 + 2e^- -> 2Cl^-"),
        .init(id:"ox02", kind:.oxidant, agent:"I_2", name:"ヨウ素", note:"", product:"2I^-", equation:"I_2 + 2e^- -> 2I^-"),
        .init(id:"ox03", kind:.oxidant, agent:"H_2O_2", name:"過酸化水素", note:"", product:"2H_2O", equation:"H_2O_2 + 2H^+ + 2e^- -> 2H_2O"),
        .init(id:"ox04", kind:.oxidant, agent:"Cr_2O_7^{2-}", name:"二クロム酸イオン", note:"", product:"2Cr^{3+}", equation:"Cr_2O_7^{2-} + 14H^+ + 6e^- -> 2Cr^{3+} + 7H_2O"),
        .init(id:"ox05", kind:.oxidant, agent:"H_2SO_4", name:"熱濃硫酸", note:"熱濃", product:"SO_2", equation:"H_2SO_4 + 2H^+ + 2e^- -> SO_2 + 2H_2O"),
        .init(id:"ox06", kind:.oxidant, agent:"O_3", name:"オゾン", note:"", product:"O_2", equation:"O_3 + 2H^+ + 2e^- -> O_2 + H_2O"),
        .init(id:"ox07", kind:.oxidant, agent:"MnO_4^-", name:"過マンガン酸イオン（酸性）", note:"酸性", product:"Mn^{2+}", equation:"MnO_4^- + 8H^+ + 5e^- -> Mn^{2+} + 4H_2O"),
        .init(id:"ox08", kind:.oxidant, agent:"MnO_4^-", name:"過マンガン酸イオン（塩基性）", note:"塩基性", product:"MnO_2", equation:"MnO_4^- + 2H_2O + 3e^- -> MnO_2 + 4OH^-"),
        .init(id:"ox09", kind:.oxidant, agent:"MnO_2", name:"酸化マンガン(IV)", note:"", product:"Mn^{2+}", equation:"MnO_2 + 4H^+ + 2e^- -> Mn^{2+} + 2H_2O"),
        .init(id:"ox10", kind:.oxidant, agent:"HNO_3", name:"濃硝酸", note:"濃", product:"NO_2", equation:"HNO_3 + H^+ + e^- -> NO_2 + H_2O"),
        .init(id:"ox11", kind:.oxidant, agent:"HNO_3", name:"希硝酸", note:"希", product:"NO", equation:"HNO_3 + 3H^+ + 3e^- -> NO + 2H_2O"),
        .init(id:"ox12", kind:.oxidant, agent:"SO_2", name:"二酸化硫黄", note:"", product:"S", equation:"SO_2 + 4H^+ + 4e^- -> S + 2H_2O"),
        // 還元剤 (半反応式: e- を放出する)
        .init(id:"red01", kind:.reductant, agent:"H_2", name:"水素", note:"", product:"2H^+", equation:"H_2 -> 2H^+ + 2e^-"),
        .init(id:"red02", kind:.reductant, agent:"Cu", name:"銅", note:"", product:"Cu^{2+}", equation:"Cu -> Cu^{2+} + 2e^-"),
        .init(id:"red03", kind:.reductant, agent:"Fe^{2+}", name:"鉄(II)イオン", note:"", product:"Fe^{3+}", equation:"Fe^{2+} -> Fe^{3+} + e^-"),
        .init(id:"red04", kind:.reductant, agent:"C_2O_4^{2-}", name:"シュウ酸イオン", note:"", product:"2CO_2", equation:"C_2O_4^{2-} -> 2CO_2 + 2e^-"),
        .init(id:"red05", kind:.reductant, agent:"H_2S", name:"硫化水素", note:"", product:"S", equation:"H_2S -> S + 2H^+ + 2e^-"),
        .init(id:"red06", kind:.reductant, agent:"SO_2", name:"二酸化硫黄", note:"", product:"SO_4^{2-}", equation:"SO_2 + 2H_2O -> SO_4^{2-} + 4H^+ + 2e^-"),
        .init(id:"red07", kind:.reductant, agent:"Sn^{2+}", name:"スズ(II)イオン", note:"", product:"Sn^{4+}", equation:"Sn^{2+} -> Sn^{4+} + 2e^-"),
        .init(id:"red08", kind:.reductant, agent:"2Cl^-", name:"塩化物イオン", note:"", product:"Cl_2", equation:"2Cl^- -> Cl_2 + 2e^-"),
        .init(id:"red09", kind:.reductant, agent:"2I^-", name:"ヨウ化物イオン", note:"", product:"I_2", equation:"2I^- -> I_2 + 2e^-"),
        .init(id:"red10", kind:.reductant, agent:"2S_2O_3^{2-}", name:"チオ硫酸イオン", note:"", product:"S_4O_6^{2-}", equation:"2S_2O_3^{2-} -> S_4O_6^{2-} + 2e^-"),
        .init(id:"red11", kind:.reductant, agent:"H_2O_2", name:"過酸化水素", note:"", product:"O_2", equation:"H_2O_2 -> O_2 + 2H^+ + 2e^-"),
        .init(id:"red12", kind:.reductant, agent:"H_2C_2O_4", name:"シュウ酸", note:"", product:"2CO_2", equation:"H_2C_2O_4 -> 2CO_2 + 2H^+ + 2e^-"),
    ]
    static var oxidants: [Reaction] { all.filter { $0.kind == .oxidant } }
    static var reductants: [Reaction] { all.filter { $0.kind == .reductant } }
}

final class StarStore: ObservableObject {
    @Published var starred: Set<String> {
        didSet { UserDefaults.standard.set(Array(starred), forKey: "starredIDs") }
    }
    init() {
        let saved = UserDefaults.standard.stringArray(forKey: "starredIDs") ?? []
        starred = Set(saved)
    }
    func toggle(_ id: String) { if starred.contains(id) { starred.remove(id) } else { starred.insert(id) } }
    func contains(_ id: String) -> Bool { starred.contains(id) }
}

// MARK: - Chemical formula rendering (LaTeX-like markup: _sub, ^{sup}, -> arrow)
struct ChemText: View {
    let markup: String
    var size: CGFloat = 17
    var weight: Font.Weight = .regular
    var body: some View { rendered }
    private var rendered: Text {
        var result = Text("")
        let chars = Array(markup)
        var i = 0
        func seg(_ s: String, kind: Int) -> Text {
            let f: Font = .system(size: kind == 0 ? size : size * 0.68, weight: weight, design: .rounded)
            let t = Text(s).font(f)
            if kind == 1 { return t.baselineOffset(-size * 0.18) }
            if kind == 2 { return t.baselineOffset(size * 0.42) }
            return t
        }
        while i < chars.count {
            let c = chars[i]
            if c == "_" {
                var j = i + 1; var s = ""
                while j < chars.count && chars[j].isNumber { s.append(chars[j]); j += 1 }
                result = result + seg(s, kind: 1); i = j
            } else if c == "^" {
                if i + 1 < chars.count && chars[i + 1] == "{" {
                    var j = i + 2; var s = ""
                    while j < chars.count && chars[j] != "}" { s.append(chars[j]); j += 1 }
                    result = result + seg(s, kind: 2); i = min(j + 1, chars.count)
                } else {
                    var j = i + 1; var s = ""
                    while j < chars.count && (chars[j].isNumber || chars[j] == "+" || chars[j] == "-") { s.append(chars[j]); j += 1 }
                    result = result + seg(s, kind: 2); i = j
                }
            } else if c == "-" && i + 1 < chars.count && chars[i + 1] == ">" {
                result = result + seg(" → ", kind: 0); i += 2
            } else if c == "（" || c == "）" {
                result = result + Text(String(c)).font(.system(size: size * 0.8, weight: weight)); i += 1
            } else {
                // group consecutive plain chars
                var s = String(c); var j = i + 1
                while j < chars.count && chars[j] != "_" && chars[j] != "^" && !(chars[j] == "-" && j + 1 < chars.count && chars[j + 1] == ">") && chars[j] != "（" && chars[j] != "）" {
                    s.append(chars[j]); j += 1
                }
                result = result + seg(s, kind: 0); i = j
            }
        }
        return result
    }
}

extension View {
    @ViewBuilder func liquidGlassCard(corner: CGFloat = 22) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        }
    }
}
