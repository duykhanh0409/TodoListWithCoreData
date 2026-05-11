import CoreData

// MARK: - CoreDataStack Model V4
// 💡 Interview: V4 demonstrates Lightweight Migration với Renaming ID
//    Thay đổi:
//    1. Rename "timestamp" → "createdAt"  (dùng renamingIdentifier)
//    2. Thêm "dueDate: Date?" optional     (lightweight: thêm attribute mới)
//    3. Thêm "notes: String?" optional     (lightweight: thêm attribute mới)
//    4. Thêm "sortOrder: Int32"            (lightweight: thêm attribute có default)
//
//    TẤT CẢ thay đổi này đều hợp lệ với Lightweight Migration — CoreData
//    tự động infer mapping model, không cần viết code chuyển đổi thủ công.

extension CoreDataStack {

    static func makeModelV4() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // MARK: 1. Entity Descriptions
        let projectEntity = NSEntityDescription()
        projectEntity.name = "Project"
        projectEntity.managedObjectClassName = NSStringFromClass(Project.self)

        let tagEntity = NSEntityDescription()
        tagEntity.name = "Tag"
        tagEntity.managedObjectClassName = NSStringFromClass(Tag.self)

        let todoEntity = NSEntityDescription()
        todoEntity.name = "TodoItem"
        todoEntity.managedObjectClassName = NSStringFromClass(TodoItem.self)

        // MARK: 2. Project Attributes (không đổi từ V3)
        let pId    = NSAttributeDescription(); pId.name = "id";        pId.attributeType = .UUIDAttributeType;   pId.isOptional = false
        let pName  = NSAttributeDescription(); pName.name = "name";    pName.attributeType = .stringAttributeType; pName.isOptional = false
        let pColor = NSAttributeDescription(); pColor.name = "colorHex"; pColor.attributeType = .stringAttributeType; pColor.isOptional = false
        let pCreated = NSAttributeDescription(); pCreated.name = "createdAt"; pCreated.attributeType = .dateAttributeType; pCreated.isOptional = false
        projectEntity.properties = [pId, pName, pColor, pCreated]

        // MARK: 3. Tag Attributes (không đổi từ V3)
        let tId    = NSAttributeDescription(); tId.name = "id";    tId.attributeType = .UUIDAttributeType;   tId.isOptional = false
        let tName  = NSAttributeDescription(); tName.name = "name"; tName.attributeType = .stringAttributeType; tName.isOptional = false
        let tColor = NSAttributeDescription(); tColor.name = "colorHex"; tColor.attributeType = .stringAttributeType; tColor.isOptional = false
        tagEntity.properties = [tId, tName, tColor]

        // MARK: 4. TodoItem Attributes — V4 Changes here!

        let todoId = NSAttributeDescription()
        todoId.name = "id"
        todoId.attributeType = .UUIDAttributeType
        todoId.isOptional = false

        let todoTitle = NSAttributeDescription()
        todoTitle.name = "title"
        todoTitle.attributeType = .stringAttributeType
        todoTitle.isOptional = false

        let todoCompleted = NSAttributeDescription()
        todoCompleted.name = "isCompleted"
        todoCompleted.attributeType = .booleanAttributeType
        todoCompleted.isOptional = false
        todoCompleted.defaultValue = false

        // 💡 V4 KEY CHANGE #1: Rename "timestamp" → "createdAt"
        // renamingIdentifier = tên CŨ trong SQLite → CoreData biết đây là cùng 1 cột
        // Nếu không set renamingIdentifier, CoreData sẽ xóa cột cũ và tạo cột mới → mất data!
        let todoCreatedAt = NSAttributeDescription()
        todoCreatedAt.name = "createdAt"
        todoCreatedAt.attributeType = .dateAttributeType
        todoCreatedAt.isOptional = false
        todoCreatedAt.renamingIdentifier = "timestamp"  // ← Đây là "chìa khóa" rename an toàn

        let todoPriority = NSAttributeDescription()
        todoPriority.name = "priority"
        todoPriority.attributeType = .integer16AttributeType
        todoPriority.isOptional = false
        todoPriority.defaultValue = 0

        // 💡 V4 KEY CHANGE #2: Thêm dueDate (Optional — lightweight tự động handle)
        let todoDueDate = NSAttributeDescription()
        todoDueDate.name = "dueDate"
        todoDueDate.attributeType = .dateAttributeType
        todoDueDate.isOptional = true   // ← Optional = có thể nil, không cần default

        // 💡 V4 KEY CHANGE #3: Thêm notes (Optional)
        let todoNotes = NSAttributeDescription()
        todoNotes.name = "notes"
        todoNotes.attributeType = .stringAttributeType
        todoNotes.isOptional = true

        // 💡 V4 KEY CHANGE #4: Thêm sortOrder (Non-optional với default = 0)
        let todoSortOrder = NSAttributeDescription()
        todoSortOrder.name = "sortOrder"
        todoSortOrder.attributeType = .integer32AttributeType
        todoSortOrder.isOptional = false
        todoSortOrder.defaultValue = 0  // ← Mọi record cũ sẽ nhận default này

        todoEntity.properties = [
            todoId, todoTitle, todoCompleted,
            todoCreatedAt,      // renamed từ timestamp
            todoPriority,
            todoDueDate,        // new optional
            todoNotes,          // new optional
            todoSortOrder       // new with default
        ]

        // MARK: 5. Relationships (không đổi từ V3)

        // Project <-> TodoItem (1-N)
        let projectToTodos = NSRelationshipDescription()
        projectToTodos.name = "items"
        projectToTodos.destinationEntity = todoEntity
        projectToTodos.deleteRule = .cascadeDeleteRule
        projectToTodos.minCount = 0
        projectToTodos.maxCount = 0

        let todoToProject = NSRelationshipDescription()
        todoToProject.name = "project"
        todoToProject.destinationEntity = projectEntity
        todoToProject.deleteRule = .nullifyDeleteRule
        todoToProject.minCount = 0
        todoToProject.maxCount = 1

        projectToTodos.inverseRelationship = todoToProject
        todoToProject.inverseRelationship = projectToTodos

        // Tag <-> TodoItem (N-N)
        let tagToTodos = NSRelationshipDescription()
        tagToTodos.name = "todos"
        tagToTodos.destinationEntity = todoEntity
        tagToTodos.deleteRule = .nullifyDeleteRule
        tagToTodos.minCount = 0
        tagToTodos.maxCount = 0

        let todoToTags = NSRelationshipDescription()
        todoToTags.name = "tags"
        todoToTags.destinationEntity = tagEntity
        todoToTags.deleteRule = .nullifyDeleteRule
        todoToTags.minCount = 0
        todoToTags.maxCount = 0

        tagToTodos.inverseRelationship = todoToTags
        todoToTags.inverseRelationship = tagToTodos

        projectEntity.properties.append(projectToTodos)
        tagEntity.properties.append(tagToTodos)
        todoEntity.properties.append(todoToProject)
        todoEntity.properties.append(todoToTags)

        model.entities = [projectEntity, tagEntity, todoEntity]
        return model
    }
}
