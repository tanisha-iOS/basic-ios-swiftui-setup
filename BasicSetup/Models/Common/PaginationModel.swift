import Foundation

struct PaginationInfo: Codable, Equatable, Sendable {
    let currentPage: Int
    let pageSize: Int
    let totalPages: Int
    let totalRecords: Int

    var hasNextPage: Bool { currentPage < totalPages }

    enum CodingKeys: String, CodingKey {
        case currentPage = "current_page"
        case pageSize = "page_size"
        case totalPages = "total_pages"
        case totalRecords = "total_records"
    }
}

struct PaginatedResult<Item: Codable & Sendable>: Codable, Sendable {
    let items: [Item]
    let pagination: PaginationInfo

    enum CodingKeys: String, CodingKey {
        case items = "data"
        case pagination
    }
}
