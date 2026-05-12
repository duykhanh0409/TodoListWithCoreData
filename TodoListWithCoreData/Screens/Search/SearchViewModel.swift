import CoreData

// MARK: - SearchViewModel
// 💡 Phase 6: Toàn bộ predicate logic được giữ trong ViewModel
//    ViewController chỉ gọi updateFilter() và đọc FRC

final class SearchViewModel {

    let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - Search State

    var searchText: String = ""
    var selectedPriority: Int16? = nil   // nil = tất cả priority
    var selectedTag: Tag? = nil          // nil = tất cả tags
    var showOverdueOnly: Bool = false

    // MARK: - FRC Factory
    // 💡 Interview: Mỗi khi filter thay đổi, ta build lại NSPredicate
    //    và tạo FRC mới — không reload thủ công

    func makeFRC() -> NSFetchedResultsController<TodoItem> {
        let request = TodoItem.fetchRequest()
        request.predicate = buildPredicate()
        request.sortDescriptors = [
            // 💡 Interview: sectionNameKeyPath = "project.name"
            //    → CoreData tự group theo Project, nil project vào section riêng
            NSSortDescriptor(keyPath: \TodoItem.project?.name, ascending: true),
            NSSortDescriptor(keyPath: \TodoItem.createdAt, ascending: false)
        ]
        request.fetchBatchSize = 20

        return NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: "project.name",   // ← group theo project
            cacheName: nil                         // nil vì predicate dynamic
        )
    }

    // MARK: - Predicate Builder
    // 💡 Interview: NSCompoundPredicate kết hợp nhiều NSPredicate với AND/OR

    func buildPredicate() -> NSPredicate? {
        var predicates: [NSPredicate] = []

        // 1. Title search — CONTAINS[cd]: case+diacritic insensitive
        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            predicates.append(
                NSPredicate(format: "title CONTAINS[cd] %@", searchText)
            )
        }

        // 2. Priority filter
        if let priority = selectedPriority {
            predicates.append(
                NSPredicate(format: "priority == %d", priority)
            )
        }

        // 3. Tag filter — Subquery predicate (many-to-many)
        // 💡 Interview: SUBQUERY dùng để filter theo relationship collection
        //    $tag là alias, trong subquery kiểm tra $tag == selectedTag
        if let tag = selectedTag {
            predicates.append(
                NSPredicate(
                    format: "SUBQUERY(tags, $tag, $tag == %@).@count > 0",
                    tag
                )
            )
        }

        // 4. Overdue filter
        // 💡 Interview: NSPredicate với Date comparison
        //    dueDate != nil AND dueDate < NOW() AND isCompleted == false
        if showOverdueOnly {
            predicates.append(
                NSPredicate(
                    format: "dueDate != nil AND dueDate < %@ AND isCompleted == false",
                    Date() as NSDate
                )
            )
        }

        // 5. Kết hợp tất cả với AND
        // Nếu không có predicate nào → return nil (fetch all)
        guard !predicates.isEmpty else { return nil }
        return NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
    }

    // MARK: - Tag Fetch (cho filter chip)

    func fetchAllTags() -> [Tag] {
        let request = Tag.sortedFetchRequest()
        return (try? context.fetch(request)) ?? []
    }
}
