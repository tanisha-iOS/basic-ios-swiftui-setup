import Foundation

// Value type + composition (`var state: ViewState = .idle` per ViewModel) rather than a BaseViewModel superclass — @Observable tracks properties on the class it's attached to, so a base/subclass split would need the macro applied at both levels.
enum ViewState<Value>: Equatable where Value: Equatable {
    case idle
    case loading
    case loaded(Value)
    case empty
    case error(APIError)

    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }

    var value: Value? {
        if case .loaded(let value) = self { return value }
        return nil
    }

    var errorMessage: String? {
        if case .error(let error) = self { return error.userMessage }
        return nil
    }
}
