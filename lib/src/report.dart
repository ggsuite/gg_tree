// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

part of 'tree.dart';

// #############################################################################
/// Hands reported changes over to the listeners.
///
/// Changes are queued: a listener that changes the tree itself does not
/// interrupt the report of the current change, so every listener gets all
/// changes in the order they have happened.
abstract final class _Reports {
  /// The number of listeners of all trees. While it is zero, changing a tree
  /// costs nothing but this check.
  static int listenerCount = 0;

  static final Queue<void Function()> _queue = Queue<void Function()>();
  static bool _isRunning = false;

  /// Adds a report to the queue
  static void add(void Function() report) => _queue.add(report);

  /// Delivers all queued reports
  static void deliver() {
    if (_isRunning || _queue.isEmpty) {
      return;
    }

    _isRunning = true;
    try {
      while (_queue.isNotEmpty) {
        _queue.removeFirst()();
      }
    } finally {
      _isRunning = false;
    }
  }
}

// #############################################################################
/// Reports the changes of a tree. The public entry points are
/// [Tree.addListener] and [Tree.removeListener].
extension _TreeReport<T extends Json> on Tree<T> {
  // ...........................................................................
  bool get _hasListeners => _listeners?.isNotEmpty ?? false;

  // ...........................................................................
  /// The nodes from this one up to the root that have listeners
  List<Tree<T>> get _observers {
    if (_Reports.listenerCount == 0) {
      return const [];
    }

    return [
      for (Tree<T>? node = this; node != null; node = node._parent)
        if (node._hasListeners) node,
    ];
  }

  // ...........................................................................
  /// Queues the report of a [change] to the listeners of the [observers]
  void _report(TreeChange<T> change, List<Tree<T>> observers) {
    if (observers.isEmpty) {
      return;
    }

    _Reports.add(() {
      for (final observer in observers) {
        for (final listener in [...?observer._listeners]) {
          // A failing listener must neither keep the others from being
          // called nor make the change itself fail.
          try {
            listener(change);
          } catch (error, stackTrace) {
            Zone.current.handleUncaughtError(error, stackTrace);
          }
        }
      }
    });
  }

  // ...........................................................................
  /// Returns the value the [query] addresses in the data of this node
  Object? _dataBefore(TreeQuery query) => query.dataPath.isEmpty
      ? <String, dynamic>{..._data}
      : _data.getOrNull<Object>(query.data);

  // ...........................................................................
  /// Queues the report of a changed value in the data of this node
  void _reportData(
    String dataPath, {
    required Object? oldValue,
    required Object? newValue,
    required List<Tree<T>> observers,
  }) {
    // Maps and lists are compared by identity, and the same instance may
    // have got another content. Only primitives can be told to be unchanged.
    final isPrimitive = newValue is! Map && newValue is! List;
    if (isPrimitive && oldValue == newValue) {
      return;
    }

    _report(
      TreeDataChange(
        node: this,
        dataPath: dataPath,
        oldValue: oldValue,
        newValue: newValue,
      ),
      observers,
    );
  }

  // ...........................................................................
  /// Queues the report of a changed key
  void _reportKey(String oldKey) {
    if (_Reports.listenerCount == 0 || oldKey == _key) {
      return;
    }

    _report(
      TreeKeyChange(node: this, oldKey: oldKey, newKey: _key),
      _observers,
    );
  }

  // ...........................................................................
  /// The position within the [parent], or -1 when nobody listens
  int _indexToReport(Tree<T>? parent) =>
      parent == null || _Reports.listenerCount == 0
      ? -1
      : parent._children.indexOf(this);

  // ...........................................................................
  /// Queues the report of a changed place in the tree.
  ///
  /// - [oldParent] and [oldIndex] The place before the change
  void _reportPlace(Tree<T>? oldParent, int oldIndex) {
    if (_Reports.listenerCount == 0) {
      return;
    }

    final newParent = _parent;
    final newIndex = _indexToReport(newParent);

    if (identical(oldParent, newParent)) {
      if (newParent != null && oldIndex != newIndex) {
        _report(
          TreeMoveChange(
            node: this,
            parent: newParent,
            oldIndex: oldIndex,
            newIndex: newIndex,
          ),
          _observers,
        );
      }
      return;
    }

    if (oldParent != null) {
      _report(
        TreeRemoveChange(node: this, parent: oldParent, index: oldIndex),
        [if (_hasListeners) this, ...oldParent._observers],
      );
    }

    if (newParent != null) {
      _report(
        TreeAddChange(node: this, parent: newParent, index: newIndex),
        _observers,
      );
    }
  }
}
