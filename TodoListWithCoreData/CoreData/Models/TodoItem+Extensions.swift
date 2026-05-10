import CoreData

// MARK: - TodoItem NSManagedObject
// 💡 Interview: @NSManaged là CoreData's version của @Published
//    CoreData tự track thay đổi — không cần setter thủ công

@objc(TodoItem)
public class TodoItem: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var isCompleted: Bool
    @NSManaged public var timestamp: Date
}

// MARK: - Fetch Request Factory

extension TodoItem {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<TodoItem> {
        return NSFetchRequest<TodoItem>(entityName: "TodoItem")
    }

    // MARK: Preset Fetch Requests

    /// Tất cả todos, sort mới nhất lên đầu
    static func allTodosFetchRequest() -> NSFetchRequest<TodoItem> {
        let request = fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \TodoItem.isCompleted, ascending: true),
            NSSortDescriptor(keyPath: \TodoItem.timestamp, ascending: false)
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
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.timestamp, ascending: false)]
        request.fetchBatchSize = 20
        return request
    }

    /// Search theo title
    static func searchFetchRequest(query: String) -> NSFetchRequest<TodoItem> {
        let request = fetchRequest()
        // CONTAINS[cd]: contains, case-insensitive, diacritic-insensitive
        request.predicate = NSPredicate(format: "title CONTAINS[cd] %@", query)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.timestamp, ascending: false)]
        return request
    }
}
