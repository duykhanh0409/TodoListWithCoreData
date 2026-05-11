import CoreData

// MARK: - TodoListViewModel
// 💡 MVVM: ViewModel giữ business logic + CoreData operations
//    ViewController chỉ handle UI rendering

final class TodoListViewModel {

    // MARK: - Dependencies
    let context: NSManagedObjectContext
    weak var coordinator: AppCoordinator?

    // MARK: - State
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
            // V4: createdAt thay cho timestamp
            req.sortDescriptors = [NSSortDescriptor(keyPath: \TodoItem.createdAt, ascending: false)]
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
        item.createdAt = Date()   // V4: đổi từ timestamp → createdAt
        item.priority = 0
        item.sortOrder = 0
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

    // MARK: - Phase 5: Batch Operations

    /// NSBatchDeleteRequest — bypass context, thao tác thẳng SQLite
    /// 💡 Interview: Không tạo NSManagedObject → cực nhanh
    ///    Nhưng PHẢI gọi mergeChanges() thủ công vì context không tự biết
    func deleteAllCompleted() {
        let request: NSFetchRequest<NSFetchRequestResult> = TodoItem.fetchRequest()
        request.predicate = NSPredicate(format: "isCompleted == true")

        let batchDelete = NSBatchDeleteRequest(fetchRequest: request)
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

    /// NSBatchUpdateRequest — cập nhật nhiều records không load vào RAM
    /// 💡 Interview: 1 SQL UPDATE statement cho toàn bộ records thỏa predicate
    func markAllDone() {
        let request = NSBatchUpdateRequest(entityName: "TodoItem")
        request.predicate = NSPredicate(format: "isCompleted == false")
        request.propertiesToUpdate = ["isCompleted": true]
        request.resultType = .updatedObjectIDsResultType

        do {
            let result = try context.execute(request) as? NSBatchUpdateResult
            let updatedIDs = result?.result as? [NSManagedObjectID] ?? []

            // 💡 Interview: Tương tự BatchDelete — PHẢI merge thủ công
            NSManagedObjectContext.mergeChanges(
                fromRemoteContextSave: [NSUpdatedObjectsKey: updatedIDs],
                into: [context]
            )
            print("✅ Marked \(updatedIDs.count) todos as done")
        } catch {
            print("❌ BatchUpdate error: \(error)")
        }
    }

    /// NSBatchInsertRequest — insert hàng loạt không tạo NSManagedObject
    /// 💡 Interview: 10-100x nhanh hơn insert từng cái
    ///    dictionaryHandler: được gọi lần lượt cho từng record, return true = dừng
    func importSampleTodos(count: Int = 500, completion: @escaping (Int) -> Void) {
        var index = 0
        let priorities: [Int16] = [0, 1, 2, 3]

        let batchInsert = NSBatchInsertRequest(
            entity: TodoItem.entity(),
            dictionaryHandler: { dict in
                guard index < count else { return true } // return true = dừng loop

                dict["id"] = UUID()
                dict["title"] = "Sample Todo #\(index + 1)"
                dict["isCompleted"] = Bool.random()
                dict["createdAt"] = Date().addingTimeInterval(Double(-index * 3600))
                dict["priority"] = priorities.randomElement() ?? 0
                dict["sortOrder"] = Int32(index)
                // dueDate, notes để nil vì là Optional

                index += 1
                return false // return false = tiếp tục
            }
        )
        batchInsert.resultType = .objectIDs

        do {
            let result = try context.execute(batchInsert) as? NSBatchInsertResult
            let insertedIDs = result?.result as? [NSManagedObjectID] ?? []

            // Merge vào viewContext để FRC + UI tự cập nhật
            NSManagedObjectContext.mergeChanges(
                fromRemoteContextSave: [NSInsertedObjectsKey: insertedIDs],
                into: [context]
            )
            print("✅ Imported \(insertedIDs.count) todos")
            completion(insertedIDs.count)
        } catch {
            print("❌ BatchInsert error: \(error)")
            completion(0)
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
