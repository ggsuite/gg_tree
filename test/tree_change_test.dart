// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

void main() {
  group('TreeDataChange', () {
    test('example() describes a changed value', () {
      final change = TreeDataChange.example();
      expect(change.node.key, 'me');
      expect(change.dataPath, 'nums/int');
      expect(change.oldValue, 1);
      expect(change.newValue, 2);
      expect(change.toString(), '/grandpa/dad/me#nums/int: 1 -> 2');
    });

    group('touches(path)', () {
      final change = TreeDataChange.example();

      for (final path in ['nums/int', 'nums', 'nums/int/deeper', '']) {
        test('returns true for "$path"', () {
          expect(change.touches(path), isTrue);
        });
      }

      for (final path in ['nums/integer', 'num', 'other']) {
        test('returns false for "$path"', () {
          expect(change.touches(path), isFalse);
        });
      }

      for (final path in ['nums.int', '/nums/int/', 'nums/', '.nums']) {
        test('returns true for "$path", which is written another way', () {
          expect(change.touches(path), isTrue);
        });
      }

      test('takes an item of a list as a part of the list', () {
        TreeDataChange<ExampleData> at(String dataPath) => TreeDataChange(
          node: change.node,
          dataPath: dataPath,
          oldValue: null,
          newValue: null,
        );

        expect(at('list[1]').touches('list'), isTrue);
        expect(at('list').touches('list[1]'), isTrue);
        expect(at('list[1]').touches('list[1]/x'), isTrue);
        expect(at('list[1][0]').touches('list[1]'), isTrue);
        expect(at('list[1]').touches('list[2]'), isFalse);
        expect(at('lists').touches('list[1]'), isFalse);
      });

      test('returns true for every path when all data were replaced', () {
        final all = TreeDataChange(
          node: Tree.example(),
          dataPath: '',
          oldValue: null,
          newValue: null,
        );
        expect(all.touches('nums/int'), isTrue);
      });
    });
  });

  group('TreeKeyChange', () {
    test('example() describes a changed key', () {
      final change = TreeKeyChange.example();
      expect(change.oldKey, 'you');
      expect(change.newKey, 'me');
      expect(change.toString(), '/grandpa/dad/me: key you -> me');
    });
  });

  group('TreeAddChange', () {
    test('example() describes an added node', () {
      final change = TreeAddChange.example();
      expect(change.parent.key, 'dad');
      expect(change.index, 0);
      expect(change.toString(), '/grandpa/dad: + me at 0');
    });
  });

  group('TreeRemoveChange', () {
    test('example() describes a removed node', () {
      final change = TreeRemoveChange.example();
      expect(change.parent.key, 'dad');
      expect(change.index, 0);
      expect(change.toString(), '/grandpa/dad: - me at 0');
    });
  });

  group('TreeMoveChange', () {
    test('example() describes a moved node', () {
      final change = TreeMoveChange.example();
      expect(change.parent.key, 'dad');
      expect(change.oldIndex, 1);
      expect(change.newIndex, 0);
      expect(change.toString(), '/grandpa/dad: me from 1 to 0');
    });
  });
}
