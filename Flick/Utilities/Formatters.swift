import Foundation

enum Formatters {
    static func year(from date: String) -> String {
        String(date.prefix(4))
    }

    static func rating(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    static func runtime(_ minutes: Int?) -> String {
        guard let minutes, minutes > 0 else { return "—" }
        let h = minutes / 60
        let m = minutes % 60
        return h == 0 ? "\(m)m" : "\(h)h \(m)m"
    }

    static func truncated(_ text: String, max: Int) -> String {
        guard text.count > max else { return text }
        return String(text.prefix(max)).trimmingCharacters(in: .whitespaces) + "…"
    }
}
