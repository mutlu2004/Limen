import '../../data/database/app_database.dart';
import '../../data/repositories/object_repository.dart';

/// Geri alınabilir tek düzenleme adımı.
abstract class EditCommand {
  const EditCommand();

  Future<void> apply(ObjectRepository repo);

  Future<void> revert(ObjectRepository repo);
}

/// Tek bir sayfa nesnesi değişikliğini geri alınabilir biçimde sarar.
class ObjectChangeCommand extends EditCommand {
  const ObjectChangeCommand({
    required this.pageId,
    required this.before,
    required this.after,
  });

  final String pageId;
  final List<PageObjectRow> before;
  final List<PageObjectRow> after;

  @override
  Future<void> apply(ObjectRepository repo) {
    return repo.applyObjectChange(before: before, after: after);
  }

  @override
  Future<void> revert(ObjectRepository repo) {
    return repo.applyObjectChange(before: after, after: before);
  }
}

/// Katman sırası değişimini geri alınabilir biçimde sarar (#18).
class ObjectOrderCommand extends EditCommand {
  const ObjectOrderCommand({
    required this.pageId,
    required this.beforeOrder,
    required this.afterOrder,
  });

  final String pageId;
  final List<String> beforeOrder;
  final List<String> afterOrder;

  @override
  Future<void> apply(ObjectRepository repo) {
    return repo.setOrder(pageId, afterOrder);
  }

  @override
  Future<void> revert(ObjectRepository repo) {
    return repo.setOrder(pageId, beforeOrder);
  }
}

/// #21 — Bellekteki komut yığını; sınır ~50 adım.
class EditHistory {
  EditHistory(this._repo, {this.limit = 50});

  final ObjectRepository _repo;
  final int limit;
  final List<EditCommand> _undo = <EditCommand>[];
  final List<EditCommand> _redo = <EditCommand>[];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoDepth => _undo.length;
  int get redoDepth => _redo.length;

  Future<void> dispatch(EditCommand command) async {
    await command.apply(_repo);
    _undo.add(command);
    if (_undo.length > limit) _undo.removeAt(0);
    _redo.clear();
  }

  Future<bool> undo() async {
    if (_undo.isEmpty) return false;
    final EditCommand command = _undo.last;
    await command.revert(_repo);
    _undo.removeLast();
    _redo.add(command);
    return true;
  }

  Future<bool> redo() async {
    if (_redo.isEmpty) return false;
    final EditCommand command = _redo.last;
    await command.apply(_repo);
    _redo.removeLast();
    _undo.add(command);
    return true;
  }

  void clear() {
    _undo.clear();
    _redo.clear();
  }
}
