import CoreData

// MARK: - CoreDataStack (V4)
// Replaces the old CoreDataManager — cleaner, testable via dependency injection

final class CoreDataStack {

    static let shared = CoreDataStack()

    let container: NSPersistentContainer

    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    // Designated init — public so tests can create in-memory variants
    init(inMemory: Bool = false) {
        // 💡 Interview: Mỗi lần nâng version, chỉ cần đổi makeModelV3() → makeModelV4()
        //    CoreData sẽ tự Lightweight-migrate SQLite cũ lên schema mới
        container = NSPersistentContainer(
            name: "TodoModel",
            managedObjectModel: CoreDataStack.makeModelV4()
        )

        let description = container.persistentStoreDescriptions.first ?? NSPersistentStoreDescription()
        
        // 💡 Interview: Bật Lightweight Migration
        description.shouldMigrateStoreAutomatically = true
        description.shouldInferMappingModelAutomatically = true
        
        if inMemory {
            description.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.persistentStoreDescriptions = [description]

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("CoreData load failed: \(error), \(error.userInfo)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        // 💡 Interview: Khi conflict, object trong context sẽ thắng store
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - Save Helper

    func saveContext(_ context: NSManagedObjectContext? = nil) {
        let ctx = context ?? viewContext
        guard ctx.hasChanges else { return }
        do {
            try ctx.save()
        } catch {
            print("❌ CoreData save error: \(error)")
        }
    }

    // MARK: - Background Context
    // 💡 Interview: newBackgroundContext() tạo private queue context
    //    Dùng khi cần làm heavy work không block main thread

    func performBackgroundTask(_ block: @escaping (NSManagedObjectContext) -> Void) {
        container.performBackgroundTask(block)
    }

    // MARK: - Child Context (for Edit/Draft screens)
    // 💡 Interview: Child context save() chỉ push lên parent (RAM)
    //    Cần save parent thêm lần nữa để ghi ra disk

    func makeChildContext() -> NSManagedObjectContext {
        let child = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        child.parent = viewContext
        child.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return child
    }

    // MARK: - Programmatic Model V1
    // 💡 Interview: Thay vì file .xcdatamodeld, ta tạo model bằng code
    //    Lợi ích: không cần file, migration rõ ràng hơn

    private static func makeModelV1() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // --- Entity: TodoItem ---
        let entity = NSEntityDescription()
        entity.name = "TodoItem"
        entity.managedObjectClassName = NSStringFromClass(TodoItem.self)

        var properties: [NSAttributeDescription] = []

        let idAttr = NSAttributeDescription()
        idAttr.name = "id"
        idAttr.attributeType = .UUIDAttributeType
        idAttr.isOptional = false
        properties.append(idAttr)

        let titleAttr = NSAttributeDescription()
        titleAttr.name = "title"
        titleAttr.attributeType = .stringAttributeType
        titleAttr.isOptional = false
        properties.append(titleAttr)

        let isCompletedAttr = NSAttributeDescription()
        isCompletedAttr.name = "isCompleted"
        isCompletedAttr.attributeType = .booleanAttributeType
        isCompletedAttr.isOptional = false
        isCompletedAttr.defaultValue = false
        properties.append(isCompletedAttr)

        let timestampAttr = NSAttributeDescription()
        timestampAttr.name = "timestamp"
        timestampAttr.attributeType = .dateAttributeType
        timestampAttr.isOptional = false
        properties.append(timestampAttr)

        entity.properties = properties
        model.entities = [entity]
        return model
    }
}
