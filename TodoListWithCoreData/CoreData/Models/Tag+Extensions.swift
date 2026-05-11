import CoreData

// MARK: - Tag NSManagedObject
// Entity for categorizing TodoItems (Many-to-Many)

@objc(Tag)
class Tag: NSManagedObject, Identifiable {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var colorHex: String
    @NSManaged var todos: Set<TodoItem>?
}

// MARK: - Fetch Request Factory
extension Tag {
    @nonobjc class func fetchRequest() -> NSFetchRequest<Tag> {
        return NSFetchRequest<Tag>(entityName: "Tag")
    }
    
    // Sort tags by name
    static func sortedFetchRequest() -> NSFetchRequest<Tag> {
        let request = fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Tag.name, ascending: true)]
        return request
    }
}
