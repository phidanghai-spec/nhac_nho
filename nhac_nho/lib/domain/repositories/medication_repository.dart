// Interface MedicationRepository cho thao tác CRUD tủ thuốc và tồn kho liều dùng.

import '../entities/medication_item.dart';

abstract class MedicationRepository {
  Future<List<MedicationItem>> getAll();
  Future<MedicationItem?> getById(int id);
  Future<int> insert(MedicationItem item);
  Future<void> update(MedicationItem item);
  Future<void> delete(int id);

  /// Điều chỉnh số liều còn lại (delta âm khi đã uống, dương khi nạp thêm/hoàn tác).
  Future<void> adjustStock(int id, int delta);
}
