import CoreData

// MARK: - TodoItem NSManagedObject
// 💡 Interview: @NSManaged là CoreData's version của @Published
//    CoreData tự track thay đổi — không cần setter thủ công

@objc(TodoItem)
class TodoItem: NSManagedObject, Identifiable {
    // V1
    @NSManaged var id: UUID
    @NSManaged var title: String
    @NSManaged var isCompleted: Bool

    // V4: "timestamp" đã được RENAME thành "createdAt"
    // 💡 Interview: renamingIdentifier trong model giúp CoreData biết đây là
    //    cùng 1 cột — tự động map data cũ sang tên mới, không mất data
    @NSManaged var createdAt: Date

    // V2
    @NSManaged var priority: Int16

    // V3
    @NSManaged var project: Project?
    @NSManaged var tags: Set<Tag>?

    // V4: Các fields mới (Optional → Lightweight migration tự xử lý)
    @NSManaged var dueDate: Date?    // nil = không có due date
    @NSManaged var notes: String?    // nil = không có notes
    @NSManaged var sortOrder: Int32  // default = 0 trong model
}

// MARK: - Fetch Request Factory

extension TodoItem {

    @nonobjc class func fetchRequest() -> NSFetchRequest<TodoItem> {
        return NSFetchRequest<TodoItem>(entityName: "TodoItem")
    }

    // MARK: Preset Fetch Requests

    /// Tất cả todos, sort mới nhất lên đầu
    static func allTodosFetchRequest() -> NSFetchRequest<TodoItem> {
        let request = fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \TodoItem.isCompleted, ascending: true),
            // V4: dùng createdAt thay cho timestamp
            NSSortDescriptor(keyPath: \TodoItem.createdAt, ascending: false)
        ]
        // 💡 Interview: fetchBatchSize = CoreData chỉ load 20 objects vào RAM
        //    Khi scroll xuống mới load thêm (lazy faulting)
        request.fetchBatchSize = 20
        return request
    }

    /// Chỉ lấy todos chưa hoàn thành
    static func activeTodosFetchRequest() -> NSFetchRequest<TodoItem> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "isCompleted == false")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.createdAt, ascending: false)]
        request.fetchBatchSize = 20
        return request
    }

    /// Search theo title
    static func searchFetchRequest(query: String) -> NSFetchRequest<TodoItem> {
        let request = fetchRequest()
        // CONTAINS[cd]: contains, case-insensitive, diacritic-insensitive
        request.predicate = NSPredicate(format: "title CONTAINS[cd] %@", query)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.createdAt, ascending: false)]
        return request
    }

    // V4: Sort theo dueDate — overdue items lên đầu
    static func dueDateFetchRequest() -> NSFetchRequest<TodoItem> {
        let request = fetchRequest()
        // 💡 Interview: Compound predicate — lọc chỉ todo chưa xong và có dueDate
        request.predicate = NSPredicate(format: "isCompleted == false AND dueDate != nil")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.dueDate, ascending: true)]
        request.fetchBatchSize = 20
        return request
    }

    // MARK: - Convenience

    /// Kiểm tra todo đã quá hạn chưa
    var isOverdue: Bool {
        guard let due = dueDate else { return false }
        return !isCompleted && due < Date()
    }

    /// Priority display text
    var priorityLabel: String {
        switch priority {
        case 0: return "None"
        case 1: return "Low"
        case 2: return "Medium"
        case 3: return "High"
        default: return "None"
        }
    }
}


