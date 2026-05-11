# 🧠 Core Data Senior Interview Cheat Sheet

Tài liệu này tổng hợp các câu hỏi phỏng vấn hóc búa về Core Data, các lỗi thường gặp và best practices thực tế dựa trên kinh nghiệm xây dựng ứng dụng `TodoListWithCoreData`.

---

## 1. Core Data Migration (Phiên bản Database)

### Q1: Mỗi lần thay đổi field/properties trong Data thì có dễ không? Có ảnh hưởng gì nhiều không? (🔥 Core Interview Question)
**Answer:**
Sự thay đổi này **"Dễ"** hay **"Ảnh hưởng nhiều"** hoàn toàn phụ thuộc vào tính chất của sự thay đổi đó và bạn có tuân thủ quy trình Migration không.

**1. Hậu quả nếu sửa trực tiếp (App Crash):**
- Nếu app đã lên App Store, và bạn **âm thầm sửa/xoá** properties trong file Model hiện tại, khi user cập nhật app, **App sẽ Crash ngay lập tức khi khởi động** (Lỗi `NSPersistentStoreIncompatibleVersionHashError`).
- **Lý do:** Core Data dùng mã Version Hash để kiểm tra. Nếu cấu trúc code lệch với file SQLite dưới disk, nó sẽ chặn không cho mở Database.

**2. RẤT DỄ nếu dùng Lightweight Migration:**
- Thêm Entity mới, Thêm Attribute mới, Thêm Relationship mới, hoặc đổi thuộc tính thành Optional.
- Chỉ cần tạo Model Version mới (V2, V3), cấu hình `shouldMigrateStoreAutomatically = true`, Core Data sẽ tự động cập nhật database ngầm dưới nền cực kỳ nhanh chóng.

**3. RẤT KHÓ VÀ ẢNH HƯỞNG NHIỀU nếu cần Heavyweight Migration:**
- Đổi kiểu dữ liệu (String -> Int), Gộp 2 cột thành 1, Đổi tên cột, Tách 1 Entity thành 2 Entity.
- Bạn phải tạo **Mapping Model**, tự viết code Swift để hướng dẫn Core Data cách chuyển đổi từng data cũ sang mới. Quá trình này chạy rất chậm, ăn nhiều RAM và có thể làm treo app lúc khởi động nếu database quá lớn.

### Q2: Khác biệt giữa Lightweight Migration và Heavyweight Migration?
**Answer:**
- **Lightweight Migration (Nhẹ, tự động):** 
  - Áp dụng khi bạn thực hiện các thay đổi đơn giản: *Thêm/Xoá bảng (Entity), Thêm/Xoá cột (Attribute), Thêm khoá ngoại (Relationship), hoặc làm một cột trở thành Optional.*
  - Cực kỳ nhanh. Core Data tự động suy luận (infer) cách chuyển đổi.
- **Heavyweight Migration (Nặng, thủ công):**
  - Áp dụng khi có thay đổi phức tạp: *Gộp 2 cột `firstName` và `lastName` thành `fullName`, chuyển đổi kiểu dữ liệu (String -> Date), chia tách 1 Entity thành 2.*
  - Bạn phải tự tạo một file **Mapping Model**, tự viết code để xử lý logic chuyển đổi từng record. Quá trình này rất chậm và có thể gây nghẽn RAM/chậm lúc khởi động app.

### Q3: Tại sao ta có thể Migrate thẳng từ V1 -> V3 mà không cần deploy V2?
**Answer:**
Trong Lightweight Migration, ta không cần phải migrate "tuần tự" qua từng step nếu như tổng hợp các thay đổi từ V1 tới phiên bản mới nhất vẫn thỏa mãn điều kiện của Lightweight. Core Data sẽ đọc file SQLite cũ (V1) và tự động nhận diện tất cả các cột/bảng mới cần thêm để đạt được cấu trúc của V3 trong duy nhất một bước.

### Q4: Hai dòng lệnh này có ý nghĩa gì? Có bắt buộc không?
```swift
description.shouldMigrateStoreAutomatically = true
description.shouldInferMappingModelAutomatically = true
```
**Answer:**
- Từ iOS 10 trở đi, Apple đã **bật mặc định `true`** cho 2 tuỳ chọn này khi dùng `NSPersistentContainer`. Nên thực ra là không bắt buộc.
- **Tác dụng:** Nó cho phép Core Data tự động thực hiện Lightweight Migration nếu phát hiện có sự chênh lệch Version Hash.
- **Best Practice:** Các Senior developer luôn viết tường minh 2 dòng này ra để **document lại code**, báo cho người sau biết hệ thống đang dùng tính năng tự động Migration. Nếu muốn viết Heavyweight Migration, ta phải tắt `shouldInfer...` thành `false`.

---

## 2. Child Context (Draft Mode)

### Q5: Làm sao để làm tính năng "Form Edit", user có thể sửa dữ liệu, nhưng nếu ấn "Cancel" thì không làm bẩn (dirty) Database?
**Answer:**
- Sử dụng **Child Context** (`NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)`).
- Gán `childContext.parent = mainContext`.
- Fetch object muốn sửa thông qua `childContext.object(with: objectID)`. Object này là một bản copy an toàn.
- Nếu **Cancel**: Ta chỉ cần gọi `childContext.rollback()` hoặc vứt thẳng child context đó đi. Main context không hề bị ảnh hưởng.
- Nếu **Save**: 
  1. Gọi `childContext.save()` -> Dữ liệu đẩy lên vùng nhớ RAM của Parent Context.
  2. Gọi `parentContext.save()` -> Dữ liệu chính thức được ghi xuống ổ cứng (Disk / SQLite).

---

## 3. Swift 6 Access Control (Lỗi: Ambiguous Implicit Access Level)

### Q6: Tại sao để `public class Project: NSManagedObject` lại gây lỗi compiler trong Swift 6?
**Answer:**
- Trong Swift 6 (SE-0409), quy tắc Access Control cho việc Import Module bị thắt chặt để bảo vệ *Module Boundaries*.
- Khi bạn đặt `public class`, bạn đang phơi bày class đó ra **Public Interface** của App/Framework. Tuy nhiên, class này lại kế thừa `NSManagedObject` của thư viện `CoreData` (vốn chỉ được import theo kiểu `internal`).
- Điều này gây rò rỉ API (Leaking API). Để giải quyết, hoặc phải đổi thành `public import CoreData`, hoặc **cách tốt nhất** là đổi class thành `internal class` (bằng cách bỏ chữ `public` đi) do các Model này chỉ dùng nội bộ trong App Target.

---

## 4. Debugging & Observability

### Q7: Làm sao để xem trực tiếp các câu lệnh SQL mà Core Data đang chạy?
**Answer:**
- Mở **Edit Scheme** trong Xcode.
- Ở tab **Arguments Passed On Launch**, thêm cờ:
  `-com.apple.CoreData.SQLDebug 3`
- (Số 1-4 thể hiện độ chi tiết). Khi chạy app, console sẽ in ra tất cả các lệnh `SELECT`, `INSERT`, `UPDATE` y hệt như hệ thống Backend. Đây là công cụ đắc lực để tối ưu hoá hiệu năng (như phát hiện query N+1, load thiếu data...).

### Q8: Làm sao để mở file SQLite để kiểm tra Database bằng GUI?
**Answer:**
- In đường dẫn DB ra console: `print(NSPersistentContainer.defaultDirectoryURL().path)`
- Mở Finder, ấn `Cmd + Shift + G` và dán đường dẫn vào.
- Dùng các phần mềm DB như **DB Browser for SQLite** hoặc **TablePlus** để mở file `TodoModel.sqlite`.
