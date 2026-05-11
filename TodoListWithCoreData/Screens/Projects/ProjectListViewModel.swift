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
    func makeFRC() -> NSFetchedResultsController<Project> {
        let request = Project.sortedFetchRequest()
        return NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
    }

    // MARK: - CRUD

    func addProject(name: String, colorHex: String = "#007AFF") {
        let project = Project(context: context)
        project.id = UUID()
        project.name = name
        project.colorHex = colorHex
        project.createdAt = Date()
        save()
    }

    func delete(_ project: Project) {
        context.delete(project)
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
