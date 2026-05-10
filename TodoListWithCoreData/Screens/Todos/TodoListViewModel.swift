import CoreData

// MARK: - TodoListViewModel
// 💡 MVVM: ViewModel giữ business logic + CoreData operations
//    ViewController chỉ handle UI rendering

final class TodoListViewModel {

    // MARK: - Dependencies
    let context: NSManagedObjectContext
    weak var coordinator: AppCoordinator?

    // MARK: - State
    // Dùng closure callback thay vì Combine (UIKit friendly)
    var onDataChanged: (() -> Void)?

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - FetchedResultsController Factory
    // 💡 Interview: FRC thay thế @FetchRequest trong UIKit
    //    Tự động observe context và notify delegate khi data thay đổi

    func makeFRC(filter: FilterOption = .all) -> NSFetchedResultsController<TodoItem> {
        let request: NSFetchRequest<TodoItem>

        switch filter {
        case .all:
            request = TodoItem.allTodosFetchRequest()
        case .active:
            request = TodoItem.activeTodosFetchRequest()
        case .completed:
            let req = TodoItem.fetchRequest()
            req.predicate = NSPredicate(format: "isCompleted == true")
            req.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.timestamp, ascending: false)]
            req.fetchBatchSize = 20
            request = req
        }

        return NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            // 💡 Interview: sectionNameKeyPath tự động tạo sections
            //    "isCompleted" → section "0" (active) và "1" (completed)
            sectionNameKeyPath: filter == .all ? "isCompleted" : nil,
            cacheName: nil
        )
    }

    // MARK: - CRUD Operations

    func addTodo(title: String) {
        let item = TodoItem(context: context)
        item.id = UUID()
        item.title = title
        item.isCompleted = false
        item.timestamp = Date()
        save()
    }

    func toggleCompletion(_ item: TodoItem) {
        item.isCompleted.toggle()
        save()
    }

    func delete(_ item: TodoItem) {
        context.delete(item)
        save()
    }

    // MARK: - Batch Operations (Preview — sẽ dùng ở Phase 4)

    /// Xóa tất cả completed — không load vào RAM
    /// 💡 Interview: NSBatchDeleteRequest bypass context, thao tác thẳng xuống SQLite
    func deleteAllCompleted() {
        let request: NSFetchRequest<NSFetchRequestResult> = TodoItem.fetchRequest()
        request.predicate = NSPredicate(format: "isCompleted == true")

        let batchDelete = NSBatchDeleteRequest(fetchRequest: request)
        // resultType = objectIDs để có thể merge vào context
        batchDelete.resultType = .resultTypeObjectIDs

        do {
            let result = try context.execute(batchDelete) as? NSBatchDeleteResult
            let deletedIDs = result?.result as? [NSManagedObjectID] ?? []

            // 💡 Interview: PHẢI merge manually vì Batch bypass context
            NSManagedObjectContext.mergeChanges(
                fromRemoteContextSave: [NSDeletedObjectsKey: deletedIDs],
                into: [context]
            )
        } catch {
            print("❌ BatchDelete error: \(error)")
        }
    }

    // MARK: - Private

    private func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            print("❌ Save error: \(error)")
        }
    }
}

// MARK: - FilterOption

enum FilterOption: Int, CaseIterable {
    case all, active, completed

    var title: String {
        switch self {
        case .all:       return "All"
        case .active:    return "Active"
        case .completed: return "Completed"
        }
    }
}
