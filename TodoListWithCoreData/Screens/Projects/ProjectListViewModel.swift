import CoreData

// MARK: - ProjectListViewModel

final class ProjectListViewModel {

    let context: NSManagedObjectContext
    weak var coordinator: AppCoordinator?

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - FRC
    // 💡 Không dùng sectionNameKeyPath vì Project chỉ có 1 flat list
    func makeFRC() -> NSFetchedResultsController<TodoItem> {
        let request = TodoItem.allTodosFetchRequest()
        return NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: "isCompleted",
            cacheName: nil
        )
    }

    // MARK: - CRUD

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

    private func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            print("❌ Save error: \(error)")
        }
    }
}
