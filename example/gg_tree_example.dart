#!/usr/bin/env dart

// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

// ignore_for_file: avoid_print

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

void main() {
  // Inherit values
  final app = Tree<Json>(
    key: 'app',
    data: {'color': 'blue'},
    children: [Tree<Json>(key: 'page', data: {})],
  );

  final page = app.childByPath('page');
  print(page.get<String>('#color')); // blue
  print(page.getWithOriginOrNull<String>('#color')!.origin); // app

  // Listen to changes
  void onChange(TreeChange<Json> change) {
    switch (change) {
      case TreeDataChange(:final node, :final dataPath, :final newValue):
        print('${node.path}#$dataPath is $newValue now');
      case TreeAddChange(:final node, :final parent):
        print('${node.key} was added to ${parent.path}');
      case TreeRemoveChange() || TreeMoveChange() || TreeKeyChange():
        print('$change');
    }
  }

  app.addListener(onChange);
  page.set('#color', 'red', extend: true); // /page#color is red now

  // Order the children
  app.insertChild(0, Tree<Json>(key: 'intro', data: {})); // intro, page
  app.insertChild(1, app.childByPath('intro')); // page, intro
  print(app.children.map((e) => e.key)); // (page, intro)

  app.removeListener(onChange);
}
