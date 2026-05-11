import CoreData

// MARK: - TodoFormViewModel
// 💡 Sử dụng "Child Context" pattern để làm Draft mode

final class TodoFormViewModel {

    let parentContext: NSManagedObjectContext
    let childContext: NSManagedObjectContext
    let draftTodo: TodoItem

    init(parentContext: NSManagedObjectContext, existingTodo: TodoItem? = nil) {
        self.parentContext = parentContext

        // 1. Tạo Child Context
        self.childContext = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        self.childContext.parent = parentContext

        // 2. Lấy TodoItem TRONG Child Context (Rất quan trọng!)
        if let existing = existingTodo {
            // Lấy object hiện tại copy sang child context
            self.draftTodo = childContext.object(with: existing.objectID) as! TodoItem
        } else {
            // Tạo object mới thẳng vào child context
            self.draftTodo = TodoItem(context: childContext)
            self.draftTodo.id = UUID()
            self.draftTodo.isCompleted = false
            self.draftTodo.timestamp = Date()
            self.draftTodo.priority = 0
            self.draftTodo.title = ""
        }
    }

    // Lấy tên project hiện tại
    var projectName: String {
        draftTodo.project?.name ?? "No Project"
    }

    // Lấy số tags
    var tagCountText: String {
        let count = draftTodo.tags?.count ?? 0
        return count == 0 ? "None" : "\(count) selected"
    }

    func updateTitle(_ title: String) {
        draftTodo.title = title
    }

    func updatePriority(_ priority: Int16) {
        draftTodo.priority = priority
    }

    func updateProject(_ project: Project?) {
        // Nếu chọn project từ parent context, phải lấy nó sang child context trước
        if let project = project {
            draftTodo.project = childContext.object(with: project.objectID) as? Project
        } else {
            draftTodo.project = nil
        }
    }

    // MARK: - Actions

    func save() -> Bool {
        // Ràng buộc data
        guard !draftTodo.title.trimmingCharacters(in: .whitespaces).isEmpty else { return false }

        do {
            // 1. Lưu thay đổi từ Child -> Parent (RAM)
            if childContext.hasChanges {
                try childContext.save()
            }

            // 2. Lưu thay đổi từ Parent -> SQLite (Disk)
            if parentContext.hasChanges {
                try parentContext.save()
            }
            return true
        } catch {
            print("❌ Child context save error: \(error)")
            return false
        }
    }

    func cancel() {
        // Rollback mọi thứ, vứt Child Context đi
        childContext.rollback()
    }
}
