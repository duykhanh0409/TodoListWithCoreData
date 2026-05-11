import CoreData

// MARK: - CoreDataStack Model V3
extension CoreDataStack {
    
    // 💡 Interview: Lightweight Migration V1 -> V2 -> V3
    // Vì ta dùng programmatic model, CoreData tự infer mapping model
    // từ metadata của SQLite (đang là V1) sang Model V3 mà ta cung cấp.
    // Các thay đổi hợp lệ: Thêm class mới (Project, Tag), thêm attributes, thêm relationship.
    
    static func makeModelV3() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()
        
        // 1. Entities
        let projectEntity = NSEntityDescription()
        projectEntity.name = "Project"
        projectEntity.managedObjectClassName = NSStringFromClass(Project.self)
        
        let tagEntity = NSEntityDescription()
        tagEntity.name = "Tag"
        tagEntity.managedObjectClassName = NSStringFromClass(Tag.self)
        
        let todoEntity = NSEntityDescription()
        todoEntity.name = "TodoItem"
        todoEntity.managedObjectClassName = NSStringFromClass(TodoItem.self)
        
        // 2. Attributes
        
        // Project Attributes
        let pId = NSAttributeDescription(); pId.name = "id"; pId.attributeType = .UUIDAttributeType; pId.isOptional = false
        let pName = NSAttributeDescription(); pName.name = "name"; pName.attributeType = .stringAttributeType; pName.isOptional = false
        let pColor = NSAttributeDescription(); pColor.name = "colorHex"; pColor.attributeType = .stringAttributeType; pColor.isOptional = false
        let pCreated = NSAttributeDescription(); pCreated.name = "createdAt"; pCreated.attributeType = .dateAttributeType; pCreated.isOptional = false
        projectEntity.properties = [pId, pName, pColor, pCreated]
        
        // Tag Attributes
        let tId = NSAttributeDescription(); tId.name = "id"; tId.attributeType = .UUIDAttributeType; tId.isOptional = false
        let tName = NSAttributeDescription(); tName.name = "name"; tName.attributeType = .stringAttributeType; tName.isOptional = false
        let tColor = NSAttributeDescription(); tColor.name = "colorHex"; tColor.attributeType = .stringAttributeType; tColor.isOptional = false
        tagEntity.properties = [tId, tName, tColor]
        
        // TodoItem Attributes
        let todoId = NSAttributeDescription(); todoId.name = "id"; todoId.attributeType = .UUIDAttributeType; todoId.isOptional = false
        let todoTitle = NSAttributeDescription(); todoTitle.name = "title"; todoTitle.attributeType = .stringAttributeType; todoTitle.isOptional = false
        let todoCompleted = NSAttributeDescription(); todoCompleted.name = "isCompleted"; todoCompleted.attributeType = .booleanAttributeType; todoCompleted.isOptional = false; todoCompleted.defaultValue = false
        let todoTimestamp = NSAttributeDescription(); todoTimestamp.name = "timestamp"; todoTimestamp.attributeType = .dateAttributeType; todoTimestamp.isOptional = false
        let todoPriority = NSAttributeDescription(); todoPriority.name = "priority"; todoPriority.attributeType = .integer16AttributeType; todoPriority.isOptional = false; todoPriority.defaultValue = 0
        todoEntity.properties = [todoId, todoTitle, todoCompleted, todoTimestamp, todoPriority]
        
        // 3. Relationships
        
        // Project <-> TodoItem (1-N)
        let projectToTodos = NSRelationshipDescription()
        projectToTodos.name = "items"
        projectToTodos.destinationEntity = todoEntity
        projectToTodos.deleteRule = .cascadeDeleteRule // Xóa Project -> xóa todos
        projectToTodos.minCount = 0
        projectToTodos.maxCount = 0 // to-many
        
        let todoToProject = NSRelationshipDescription()
        todoToProject.name = "project"
        todoToProject.destinationEntity = projectEntity
        todoToProject.deleteRule = .nullifyDeleteRule
        todoToProject.minCount = 0
        todoToProject.maxCount = 1 // to-one
        
        projectToTodos.inverseRelationship = todoToProject
        todoToProject.inverseRelationship = projectToTodos
        
        // Tag <-> TodoItem (N-N)
        let tagToTodos = NSRelationshipDescription()
        tagToTodos.name = "todos"
        tagToTodos.destinationEntity = todoEntity
        tagToTodos.deleteRule = .nullifyDeleteRule
        tagToTodos.minCount = 0
        tagToTodos.maxCount = 0 // to-many
        
        let todoToTags = NSRelationshipDescription()
        todoToTags.name = "tags"
        todoToTags.destinationEntity = tagEntity
        todoToTags.deleteRule = .nullifyDeleteRule
        todoToTags.minCount = 0
        todoToTags.maxCount = 0 // to-many
        
        tagToTodos.inverseRelationship = todoToTags
        todoToTags.inverseRelationship = tagToTodos
        
        // Add relationships to properties
        projectEntity.properties.append(projectToTodos)
        tagEntity.properties.append(tagToTodos)
        todoEntity.properties.append(todoToProject)
        todoEntity.properties.append(todoToTags)
        
        model.entities = [projectEntity, tagEntity, todoEntity]
        return model
    }
}
