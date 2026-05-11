import CoreData

// MARK: - Project NSManagedObject
// Entity for grouping TodoItems

@objc(Project)
class Project: NSManagedObject, Identifiable {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var colorHex: String
    @NSManaged var createdAt: Date
    @NSManaged var items: Set<TodoItem>?
}

// MARK: - Fetch Request Factory
extension Project {
    @nonobjc class func fetchRequest() -> NSFetchRequest<Project> {
        return NSFetchRequest<Project>(entityName: "Project")
    }
    
    // Sort projects by name
    static func sortedFetchRequest() -> NSFetchRequest<Project> {
        let request = fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Project.name, ascending: true)]
        return request
    }
}
