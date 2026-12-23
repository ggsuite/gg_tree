// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

// .............................................................................
/// Is called with every change of a tree, see [Tree.addListener]
typedef TreeListener<T extends Json> = void Function(TreeChange<T> change);

// #############################################################################
/// A change of a tree, reported to the listeners of [Tree.addListener]
sealed class TreeChange<T extends Json> {
  /// Constructor
  /// - [node] The node that has changed
  const TreeChange({required this.node});

  /// The node that has changed
  final Tree<T> node;
}

// #############################################################################
/// A value within the data of a node has been written or removed
final class TreeDataChange<T extends Json> extends TreeChange<T> {
  /// Constructor
  /// - [dataPath] The path of the value within the data of the node
  /// - [oldValue] The value before the change
  /// - [newValue] The value after the change
  const TreeDataChange({
    required super.node,
    required this.dataPath,
    required this.oldValue,
    required this.newValue,
  });

  /// Example instance for test purposes
  static TreeDataChange<ExampleData> example() => TreeDataChange(
    node: Tree.example(),
    dataPath: 'nums/int',
    oldValue: 1,
    newValue: 2,
  );

  /// The path of the value within the data of the node, e.g. `nums/int`.
  /// It is empty when the data has been replaced as a whole.
  final String dataPath;

  /// The value before the change. Null when there was none.
  final Object? oldValue;

  /// The value after the change. Null when it has been removed.
  final Object? newValue;

  /// Returns true if the change touches the value at [path].
  ///
  /// This is the case when the value itself, something within it or
  /// something it is a part of has changed. The [path] can be written the
  /// way queries write it: `a/b`, `a.b` or `/a/b/`. An item of a list is
  /// within the list: `list[1]` touches `list`.
  bool touches(String path) {
    if (dataPath.isEmpty || path.isEmpty || dataPath == path) {
      return true;
    }

    final own = _segmentsOf(dataPath);
    final other = _segmentsOf(path);
    final shared = own.length < other.length ? own.length : other.length;

    for (var i = 0; i < shared; i++) {
      if (own[i] != other[i]) {
        return false;
      }
    }
    return true;
  }

  /// Splits at `/` and `.`, and before the `[` of an index
  static List<String> _segmentsOf(String path) => path
      .split(_separators)
      .where((segment) => segment.isNotEmpty)
      .toList(growable: false);

  static final RegExp _separators = RegExp(r'[/.]|(?=\[)');

  @override
  String toString() => '${node.path}#$dataPath: $oldValue -> $newValue';
}

// #############################################################################
/// A node has got another key
final class TreeKeyChange<T extends Json> extends TreeChange<T> {
  /// Constructor
  /// - [oldKey] The key before the change
  /// - [newKey] The key after the change
  const TreeKeyChange({
    required super.node,
    required this.oldKey,
    required this.newKey,
  });

  /// Example instance for test purposes
  static TreeKeyChange<ExampleData> example() =>
      TreeKeyChange(node: Tree.example(), oldKey: 'you', newKey: 'me');

  /// The key before the change
  final String oldKey;

  /// The key after the change
  final String newKey;

  @override
  String toString() => '${node.path}: key $oldKey -> $newKey';
}

// #############################################################################
/// A node has been added to a parent
final class TreeAddChange<T extends Json> extends TreeChange<T> {
  /// Constructor
  /// - [parent] The parent the node has been added to
  /// - [index] The position of the node among the children of the parent
  const TreeAddChange({
    required super.node,
    required this.parent,
    required this.index,
  });

  /// Example instance for test purposes
  static TreeAddChange<ExampleData> example() {
    final node = Tree.example();
    return TreeAddChange(node: node, parent: node.parent!, index: 0);
  }

  /// The parent the node has been added to
  final Tree<T> parent;

  /// The position of the node among the children of the parent
  final int index;

  @override
  String toString() => '${parent.path}: + ${node.key} at $index';
}

// #############################################################################
/// A node has been removed from its parent
final class TreeRemoveChange<T extends Json> extends TreeChange<T> {
  /// Constructor
  /// - [parent] The parent the node has been removed from
  /// - [index] The former position of the node among the children
  const TreeRemoveChange({
    required super.node,
    required this.parent,
    required this.index,
  });

  /// Example instance for test purposes
  static TreeRemoveChange<ExampleData> example() {
    final node = Tree.example();
    return TreeRemoveChange(node: node, parent: node.parent!, index: 0);
  }

  /// The parent the node has been removed from
  final Tree<T> parent;

  /// The former position of the node among the children of the parent
  final int index;

  @override
  String toString() => '${parent.path}: - ${node.key} at $index';
}

// #############################################################################
/// A node has got another position among its siblings
final class TreeMoveChange<T extends Json> extends TreeChange<T> {
  /// Constructor
  /// - [parent] The parent of the node
  /// - [oldIndex] The position before the change
  /// - [newIndex] The position after the change
  const TreeMoveChange({
    required super.node,
    required this.parent,
    required this.oldIndex,
    required this.newIndex,
  });

  /// Example instance for test purposes
  static TreeMoveChange<ExampleData> example() {
    final node = Tree.example();
    return TreeMoveChange(
      node: node,
      parent: node.parent!,
      oldIndex: 1,
      newIndex: 0,
    );
  }

  /// The parent of the node
  final Tree<T> parent;

  /// The position before the change
  final int oldIndex;

  /// The position after the change
  final int newIndex;

  @override
  String toString() =>
      '${parent.path}: ${node.key} from $oldIndex to $newIndex';
}
