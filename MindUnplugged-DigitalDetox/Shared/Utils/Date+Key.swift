
import Foundation

extension Date {
    var dayKey: String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar.current
        fmt.timeZone = .current
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: self)
    }
}
