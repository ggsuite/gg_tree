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
  /// The number of listeners of all trees. While it is zero, a change does
  /// not look for the nodes that observe it.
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

    // Who listens is decided now, at the time of the change. The lists are
    // replaced and never changed, see [Tree.addListener].
    final listeners = [for (final observer in observers) observer._listeners!];

    _Reports.add(() {
      for (var i = 0; i < observers.length; i++) {
        final observer = observers[i];
        for (final listener in listeners[i]) {
          if (!observer._isListening(listener, listeners[i])) {
            continue;
          }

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
  /// Returns false when [listener] has been removed since [listenersBefore]
  bool _isListening(
    TreeListener<T> listener,
    List<TreeListener<T>> listenersBefore,
  ) =>
      identical(_listeners, listenersBefore) ||
      (_listeners?.contains(listener) ?? false);

  // ...........................................................................
  /// Returns the value [Tree.set] is about to replace, or null when it cannot
  /// be read. The write that follows then fails with an error of its own.
  Object? _dataBefore(TreeQuery query) {
    if (query.dataPath.isEmpty) {
      return <String, dynamic>{..._data};
    }

    try {
      return _data.getOrNull<Object>(query.data);
    } catch (_) {
      return null;
    }
  }

  // ...........................................................................
  /// Returns the value [Tree.remove] is about to take away. As there, each
  /// segment is a key, and never an index into a list.
  Object? _dataToRemove(TreeQuery query) {
    if (query.dataPath.isEmpty) {
      return <String, dynamic>{..._data};
    }

    Object? value = _data;
    for (final segment in query.dataPath.split('/')) {
      if (value is! Map) {
        return null;
      }
      value = value[segment];
    }
    return value;
  }

  // ...........................................................................
  /// Queues the report of a changed value in the data of this node
  void _reportData(
    String dataPath, {
    required Object? oldValue,
    required Object? newValue,
    required List<Tree<T>> observers,
  }) {
    if (observers.isEmpty) {
      return;
    }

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
    if (oldKey == _key) {
      return;
    }

    final observers = _observers;
    if (observers.isNotEmpty) {
      _report(
        TreeKeyChange(node: this, oldKey: oldKey, newKey: _key),
        observers,
      );
    }
  }

  // ...........................................................................
  /// Queues the report of a changed place in the tree.
  ///
  /// - [oldParent] and [oldIndex] The place before the change
  /// - [newIndex] The position within the parent the node has now
  void _reportPlace(Tree<T>? oldParent, int oldIndex, int newIndex) {
    if (_Reports.listenerCount == 0) {
      return;
    }

    final newParent = _parent;

    if (!identical(oldParent, newParent)) {
      if (oldParent != null) {
        _reportRemoved(oldParent, oldIndex);
      }
      if (newParent != null) {
        _reportAdded(newParent, newIndex, _observers);
      }
    } else if (newParent != null && oldIndex != newIndex) {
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
  }

  // ...........................................................................
  /// Queues the report that this node has been taken out of [oldParent]
  void _reportRemoved(Tree<T> oldParent, int oldIndex) {
    if (_Reports.listenerCount == 0) {
      return;
    }

    _report(TreeRemoveChange(node: this, parent: oldParent, index: oldIndex), [
      if (_hasListeners) this,
      ...oldParent._observers,
    ]);
  }

  // ...........................................................................
  /// Queues the report that this node has been put into [parent]
  void _reportAdded(Tree<T> parent, int index, List<Tree<T>> observers) {
    if (observers.isNotEmpty) {
      _report(
        TreeAddChange(node: this, parent: parent, index: index),
        observers,
      );
    }
  }
}
