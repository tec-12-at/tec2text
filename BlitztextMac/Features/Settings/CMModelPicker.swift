import SwiftUI

// [CM-CUSTOM F9] Auswahlliste statt Freitext für das Modell des KI-Anbieters.
// Bisher stand dort nur ein Textfeld mit dem Platzhalter „gpt-4o-mini“, ohne Hinweis, welche
// Namen gültig sind. Jetzt: die aktuellen Modelle des gewählten Anbieters mit kurzer Erklärung
// (Tooltip und Zeile darunter) plus „Anderes Modell …“ für freie Eingabe (Ollama, LM Studio,
// neue Modelle). Für „Eigene Adresse“ und OpenRouter bleibt das Textfeld.
// Die Liste veraltet: bei jedem Upstream-Update gegen die Anbieter-Dokumentation prüfen
// (docs/custom/UPDATE_WORKFLOW.md). Stand: 09.11.2026.
// Doku: docs/custom/CUSTOM_FEATURES.md › F9

struct CMModelChoice: Identifiable, Equatable {
    let id: String
    let label: String
    let help: String
}

enum CMModelChoices {
    /// Von OpenAI abgekündigte Modelle, die Tec12Text einmalig auf `recommendedOpenAI` umstellt.
    static let retiredOpenAI: Set<String> = ["gpt-4o-mini", "gpt-4.1-mini", "gpt-5-mini"]
    static let recommendedOpenAI = "gpt-6-luna"

    static func choices(for provider: AIProvider) -> [CMModelChoice] {
        switch provider {
        case .openAI:
            return [
                CMModelChoice(id: "gpt-6-luna", label: "GPT-6 Luna – empfohlen",
                              help: "Am günstigsten und sehr schnell. Für Diktat+, Sachlich und Emojis völlig ausreichend. Ca. 0,10 $ / 0,50 $ pro 1 Mio. Tokens (Eingabe/Ausgabe)."),
                CMModelChoice(id: "gpt-6.1-terra", label: "GPT-6.1 Terra",
                              help: "Schnell, formuliert längere Texte und eigene Modi (z. B. E-Mail) sorgfältiger. Ca. 1 $ / 5 $ pro 1 Mio. Tokens."),
                CMModelChoice(id: "gpt-6.1-sol", label: "GPT-6.1 Sol",
                              help: "Ausgewogen zwischen Qualität und Preis, gut für anspruchsvolle eigene Modi wie Übersetzungen. Ca. 2 $ / 10 $ pro 1 Mio. Tokens."),
                CMModelChoice(id: "gpt-6-astra", label: "GPT-6 Astra",
                              help: "Spitzenmodell von OpenAI. Für Diktate meist unnötig teuer und spürbar langsamer. Ca. 10 $ / 50 $ pro 1 Mio. Tokens."),
                CMModelChoice(id: "gpt-4o-mini", label: "GPT-4o mini (veraltet)",
                              help: "OpenAI schaltet dieses Modell am 14.01.2027 ab – danach funktionieren die KI-Modi damit nicht mehr. Nachfolger laut OpenAI: GPT-6 Luna."),
            ]
        case .anthropic:
            return [
                CMModelChoice(id: "claude-haiku-5-5", label: "Claude Haiku 5.5 – empfohlen",
                              help: "Schnell und günstig, sehr gutes Deutsch. Ideal für Diktat+ und Sachlich."),
                CMModelChoice(id: "claude-sonnet-5-5", label: "Claude Sonnet 5.5",
                              help: "Ausgewogen, für längere Texte und eigene Modi."),
                CMModelChoice(id: "claude-opus-5-5", label: "Claude Opus 5.5",
                              help: "Stärkstes Claude-Modell, für Diktate meist zu teuer und langsamer."),
            ]
        case .gemini:
            return [
                CMModelChoice(id: "gemini-3.5-flash-lite", label: "Gemini 3.5 Flash-Lite – empfohlen",
                              help: "Am schnellsten und günstigsten bei Google, reicht für kurze Umformulierungen."),
                CMModelChoice(id: "gemini-3.6-flash", label: "Gemini 3.6 Flash",
                              help: "Ausgewogen, bessere Formulierungen bei längeren Texten."),
                CMModelChoice(id: "gemini-flash-latest", label: "Gemini Flash (immer neueste)",
                              help: "Zeigt automatisch auf das neueste Flash-Modell. Praktisch, aber Ergebnisse können sich nach einem Google-Update ändern."),
            ]
        case .mistral:
            return [
                CMModelChoice(id: "mistral-small-latest", label: "Mistral Small – empfohlen",
                              help: "Günstig und schnell, europäischer Anbieter (Server in der EU)."),
                CMModelChoice(id: "mistral-medium-latest", label: "Mistral Medium",
                              help: "Bessere Qualität für längere Texte, mittlerer Preis."),
                CMModelChoice(id: "mistral-large-latest", label: "Mistral Large",
                              help: "Stärkstes Mistral-Modell, teurer."),
            ]
        case .openRouter, .custom:
            return []
        }
    }
}

/// Einmalige Umstellung abgekündigter OpenAI-Modelle (Entscheidung vom 09.11.2026:
/// gpt-4o-mini → GPT-6 Luna). Läuft nach der Key-Übernahme aus F6.
enum CMRetiredModelMigration {
    private static let flagKey = "CMCustom.didMigrateRetiredOpenAIModel"

    static func runIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: flagKey) else { return }
        defer { defaults.set(true, forKey: flagKey) }
        guard var config = AIProviderStore.config,
              config.provider == .openAI,
              CMModelChoices.retiredOpenAI.contains(config.model) else { return }
        config.model = CMModelChoices.recommendedOpenAI
        AIProviderStore.config = config
    }
}

struct CMModelPicker: View {
    let provider: AIProvider
    @Binding var model: String
    @State private var wantsCustom = false

    private static let customTag = "__cm_custom__"

    var body: some View {
        let choices = CMModelChoices.choices(for: provider)
        if choices.isEmpty {
            TextField(provider.defaultModel, text: $model)
                .textFieldStyle(.roundedBorder)
                .font(.ui(11.5))
        } else {
            let known = choices.first { $0.id == model }
            VStack(alignment: .leading, spacing: 6) {
                Picker("", selection: Binding(
                    get: { (wantsCustom || known == nil) ? Self.customTag : model },
                    set: { newValue in
                        if newValue == Self.customTag {
                            wantsCustom = true
                        } else {
                            wantsCustom = false
                            model = newValue
                        }
                    }
                )) {
                    ForEach(choices) { choice in
                        Text(choice.label).tag(choice.id).help(choice.help)
                    }
                    Divider()
                    Text("Anderes Modell \u{2026}").tag(Self.customTag)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .help(known?.help ?? "Eigener Modellname, genau wie beim Anbieter angegeben.")

                if wantsCustom || known == nil {
                    TextField("Modellname, z.\u{202F}B. \(choices[0].id)", text: $model)
                        .textFieldStyle(.roundedBorder)
                        .font(.ui(11.5))
                }

                if let known, !wantsCustom {
                    Text(known.help)
                        .font(.ui(11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
