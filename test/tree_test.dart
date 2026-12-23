// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_golden/gg_golden.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

// .............................................................................
class TestData {
  final String key;
  final int value;

  TestData(this.key, this.value);

  factory TestData.fromJson(Json json) {
    return TestData(json['key'] as String, json['value'] as int);
  }

  Json toJson() {
    return {'key': key, 'value': value};
  }
}

// .............................................................................
void main() {
  group('Tree', () {
    late Tree<ExampleData> root;
    late Tree<ExampleData> grandpa;
    late Tree<ExampleData> dad;
    late Tree<ExampleData> me;
    late Tree<ExampleData> brother;
    late Tree<ExampleData> sister;
    late Tree<ExampleData> child;
    late Tree<ExampleData> grandchild;

    setUp(() {
      (root, grandpa, dad, me, brother, sister, child, grandchild) =
          Tree.exampleNodes();
    });

    group('toString', () {
      test('should return a string representation of the tree', () {
        expect(me.toString(), 'me');
      });
    });

    group('Tree(), Tree(), Tree.example()', () {
      test('should create an instance', () {
        expect(root, isNotNull);
      });

      group('throws, when key is not a valid JSON key', () {
        test('for root constructors', () {
          var messages = <String>[];
          try {
            Tree.example(key: 'invalid-key');
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['invalid-key is not a valid json identifier']);
        });

        test('for child constructors', () {
          var messages = <String>[];
          try {
            final root = Tree.example();
            Tree(
              key: 'invalid-child-key',
              parent: root,
              data: ExampleData.example(),
            );
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, [
            'invalid-child-key is not a valid json identifier',
          ]);
        });
      });

      group('throws, when key starts with underscore', () {
        test('for root constructors', () {
          var messages = <String>[];
          try {
            Tree.example(key: '_forbiddenKey');
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['Key "_forbiddenKey" must not start with _']);
        });

        test('for child constructors', () {
          var messages = <String>[];
          try {
            final root = Tree.example();
            Tree(
              key: '_forbiddenChildKey',
              parent: root,
              data: ExampleData.example(),
            );
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['Key "_forbiddenChildKey" must not start with _']);
        });
      });

      test('leaves all key rules to a validator of its own', () {
        final tree = Tree<ExampleData>(
          key: '_ROOT_',
          data: ExampleData({}),
          isValidJsonKey: (key) => key != 'forbidden',
        );
        expect(tree.key, '_ROOT_');
        expect(() => tree.key = 'forbidden', throwsException);
      });

      group('reassigns all children to the new parent', () {
        test('for root constructors', () {
          // Before
          expect(child.parent, same(me));
          expect(grandchild.parent, same(child));

          // Act
          final newRoot = Tree<ExampleData>(
            key: 'newRoot',
            data: ExampleData.example(),
            children: [child, grandchild],
          );

          // After
          expect(child.parent, same(newRoot));
          expect(grandchild.parent, same(newRoot));
        });
      });

      group('handles special children', () {
        test('collapses duplicate child instances to the last occurrence', () {
          final a = Tree<ExampleData>(key: 'a', data: ExampleData.example());
          final b = Tree<ExampleData>(key: 'b', data: ExampleData.example());

          final parent = Tree<ExampleData>(
            key: 'parent',
            data: ExampleData.example(),
            children: [a, b, a],
          );

          expect(parent.children.toList(), [b, a]);
          expect(a.parent, same(parent));
          expect(b.parent, same(parent));

          // The surviving child keeps its clean key
          expect(a.key, 'a');
          expect(b.key, 'b');
        });

        test('throws when a child is readonly', () {
          final a = Tree<ExampleData>(key: 'a', data: ExampleData.example());
          a.isReadOnly = true;

          var messages = <String>[];
          try {
            Tree<ExampleData>(
              key: 'parent',
              data: ExampleData.example(),
              children: [a],
            );
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['Tree node "a" is readonly']);
        });

        test('makes keys unique when a later child is readonly', () {
          final ev = ExampleData.example();
          final a = Tree<ExampleData>(key: 'x', data: ev);
          final b = Tree<ExampleData>(key: 'x', data: ev);
          final readonly = Tree<ExampleData>(key: 'ro', data: ev);
          readonly.isReadOnly = true;

          var messages = <String>[];
          try {
            Tree<ExampleData>(
              key: 'parent',
              data: ev,
              children: [a, b, readonly],
            );
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['Tree node "ro" is readonly']);

          // The children attached before the throw got unique keys
          expect(a.key, 'x0');
          expect(b.key, 'x1');
        });
      });
    });

    group('key', () {
      test('returns the key', () {
        expect(root.key, 'root');
        expect(child.key, 'child');
        expect(grandchild.key, 'grandchild');
      });
    });

    group('data', () {
      test('returns the value', () {
        expect(root.data, {
          'me': 'root',
          'hiRoot': 'Hi from root.',
          'isAncestor': true,
        });
        expect(child.data, {
          'me': 'child',
          'hiChild': 'Hi from child.',
          'isAncestor': false,
          'nums': {
            'string': 'Hello, World',
            'int': 42,
            'double': 3.14159,
            'true': true,
            'false': false,
            'null': null,
          },
        });
        expect(grandchild.data, {
          'me': 'grandchild',
          'hiGrandchild': 'Hi from grandchild.',
          'isAncestor': false,
          'nums': {
            'string': 'Hello, World',
            'int': 42,
            'double': 3.14159,
            'true': true,
            'false': false,
            'null': null,
          },
        });
      });
    });

    group('pathSegments', () {
      test('returns the path segments', () {
        expect(root.pathSegments, isEmpty);
        expect(grandpa.pathSegments, ['grandpa']);
        expect(dad.pathSegments, ['grandpa', 'dad']);
        expect(me.pathSegments, ['grandpa', 'dad', 'me']);
        expect(child.pathSegments, ['grandpa', 'dad', 'me', 'child']);
        expect(grandchild.pathSegments, [
          'grandpa',
          'dad',
          'me',
          'child',
          'grandchild',
        ]);
      });
    });

    group('path', () {
      test('returns the path as string', () {
        expect(root.path, '/');
        expect(grandpa.path, '/grandpa');
        expect(dad.path, '/grandpa/dad');
        expect(me.path, '/grandpa/dad/me');
        expect(child.path, '/grandpa/dad/me/child');
        expect(grandchild.path, '/grandpa/dad/me/child/grandchild');
      });
    });

    group('pathSimple', () {
      test('returns a simple path with only /, numbers and letters', () {
        final parent = Tree<ExampleData>(
          key: 'parent123',
          data: ExampleData.example(),
        );

        final child = Tree<ExampleData>(
          key: 'child_456',
          parent: parent,
          data: ExampleData.example(),
        );

        final grandChild = Tree<ExampleData>(
          key: 'grand_child789',
          parent: child,
          data: ExampleData.example(),
        );

        expect(grandChild.pathSimple, '/child/grandchild');
      });
    });

    group('pathToTreeMap', () {
      test('returns a map of all paths to their corresponding tree nodes', () {
        final map = root.pathToTreeMap();
        expect(map.length, 8);
        expect(map['/'], same(root));
        expect(map['/grandpa'], same(grandpa));
        expect(map['/grandpa/dad'], same(dad));
        expect(map['/grandpa/dad/me'], same(me));
        expect(map['/grandpa/dad/brother'], same(brother));
        expect(map['/grandpa/dad/sister'], same(sister));
        expect(map['/grandpa/dad/me/child'], same(child));
        expect(map['/grandpa/dad/me/child/grandchild'], same(grandchild));

        final map2 = me.pathToTreeMap();
        expect(map2.length, 3);
        expect(map2['/'], same(me));
        expect(map2['/child'], same(child));
        expect(map2['/child/grandchild'], same(grandchild));

        final map3 = me.pathToTreeMap(
          where: (node) => node.key.startsWith('g'),
        );
        expect(map3.length, 1);
        expect(map3['/child/grandchild'], same(grandchild));
      });
    });

    group('parent', () {
      test('returns the parent', () {
        expect(root.parent, isNull);
        expect(child.parent, same(me));
        expect(grandchild.parent, same(child));
      });
    });

    group('children', () {
      test('returns the children', () {
        expect(root.children.length, 1);
        expect(root.children.first, same(grandpa));
        expect(grandpa.children.length, 1);
        expect(grandpa.children.first, same(dad));
        expect(grandchild.children.length, 0);
      });
    });

    group('hasChildWithKey', () {
      test('returns true if a child with the given key exists', () {
        expect(root.hasChildWithKey('grandpa'), isTrue);
        expect(grandpa.hasChildWithKey('dad'), isTrue);
        expect(dad.hasChildWithKey('me'), isTrue);
        expect(me.hasChildWithKey('child'), isTrue);
        expect(child.hasChildWithKey('grandchild'), isTrue);
      });

      test('returns false if a child with the given key does not exist', () {
        expect(root.hasChildWithKey('dad'), isFalse);
        expect(grandpa.hasChildWithKey('me'), isFalse);
        expect(dad.hasChildWithKey('child'), isFalse);
        expect(me.hasChildWithKey('grandchild'), isFalse);
        expect(child.hasChildWithKey('nonExisting'), isFalse);
      });
    });

    group('childIterator', () {
      test('returns a child itertorator for the children of this node', () {
        final iterator = dad.childIterator;
        expect(iterator.current, me);
        expect(iterator.next, brother);
        expect(iterator.previous, isNull);
      });
    });

    group('root', () {
      test('returns the root node', () {
        expect(root.root, same(root));
        expect(grandpa.root, same(root));
        expect(dad.root, same(root));
        expect(me.root, same(root));
        expect(child.root, same(root));
        expect(grandchild.root, same(root));
      });
    });

    group('relative', () {
      test('returns the child with the given key', () {
        expect(me.relative(['']), same(me));
        expect(me.relative([]), same(me));
        expect(me.relative(['child']), same(child));
        expect(me.relative(['.', 'child']), same(child));
        expect(me.relative(['..', 'me']), same(me));
        expect(me.relative(['..', '..', 'dad']), same(dad));
        expect(me.relative(['child', 'grandchild']), same(grandchild));
        expect(me.relative(['child', '..', 'child']), same(child));
        expect(me.relative(['...', 'child']), isNull);
      });
    });

    group('absolute', () {
      test('returns the node at the given absolute path', () {
        expect(root.absolute([]), same(root));
        expect(root.absolute(['root']), isNull);
        expect(root.absolute(['grandpa']), same(grandpa));
        expect(root.absolute(['grandpa', 'dad', 'me', 'child']), same(child));
        expect(
          grandpa.absolute(['grandpa', 'dad', 'me', 'child']),
          same(child),
        );

        expect(dad.absolute(['grandpa', 'dad', 'me', 'child']), same(child));

        expect(
          me.absolute(['grandpa', 'dad', 'me', 'child', 'grandchild']),
          same(grandchild),
        );
        expect(root.absolute(['nonExisting']), isNull);
        expect(root.absolute(['grandpa', 'nonExisting']), isNull);
      });
    });

    group('childByPathOrNull', () {
      test('returns the child node at the given path or null if not found', () {
        expect(me.childByPathOrNull('/'), same(me));
        expect(me.childByPathOrNull('./'), same(me));
        expect(me.childByPathOrNull('.'), same(me));
        expect(me.childByPathOrNull('..'), same(dad));
        expect(me.childByPathOrNull('child'), same(child));
        expect(me.childByPathOrNull('child/grandchild'), same(grandchild));
        expect(me.childByPathOrNull('unknown'), isNull);
      });
    });

    group('childByPath', () {
      test('returns the child node at the given path', () {
        expect(me.childByPath('/'), same(me));
        expect(me.childByPath('./'), same(me));
        expect(me.childByPath('.'), same(me));
        expect(me.childByPath('..'), same(dad));
        expect(me.childByPath('child'), same(child));
        expect(me.childByPath('child/grandchild'), same(grandchild));
      });

      test('throws when the child node is not found', () {
        var messages = <String>[];
        try {
          me.childByPath('unknown');
        } catch (e) {
          messages = ((e as dynamic).message as String).split('\n');
        }

        expect(
          messages,
          containsAll([
            'Could not find node "unknown"',
            '',
            'Possible paths:',
            '  - .',
            '  - ./child',
            '  - ./child/grandchild',
          ]),
        );
      });
    });

    group('findNode(path)', () {
      test('Empty paths are pointed to self', () {
        expect(me.findNode(''), same(me));
      });

      group('absolute', () {
        test('returns same result as findNodeOrNull', () {
          final a = me.findNode('/grandpa/dad/me/child');
          final b = me.findNodeOrNull('/grandpa/dad/me/child');
          expect(a, same(b));
          expect(a, isNotNull);
        });

        group('throws when node is not found', () {
          test('and a child node is not found', () {
            var messages = <String>[];
            try {
              me.findNode('/grandpa/dad/me/unknown');
            } catch (e) {
              messages = ((e as dynamic).message as String).split('\n');
            }

            expect(
              messages,
              containsAll([
                'Could not find node "/grandpa/dad/me/unknown"',
                '',
                'Possible paths:',
                '  - /grandpa/dad/me',
                '  - /grandpa/dad/me/child',
                '  - /grandpa/dad/me/child/grandchild',
              ]),
            );
          });

          test('and the path has wildcards', () {
            expect(() => root.findNode('/*'), throwsException);
            expect(() => me.findNode('/*/unknown'), throwsException);
            expect(() => me.findNode('/*/*/*/unknown'), throwsException);
          });

          test('and an ancestor node is not found', () {
            var message = <String>[];
            try {
              me.findNode('/grandpa/dad/unknown');
            } catch (e) {
              message = (e as dynamic).message.toString().trim().split('\n');
            }

            expect(
              message,
              containsAll([
                'Could not find node "/grandpa/dad/unknown"',
                '',
                'Possible paths:',
                '  - /grandpa/dad',
                '  - /grandpa/dad/me',
                '  - /grandpa/dad/me/child',
                '  - /grandpa/dad/me/child/grandchild',
                '  - /grandpa/dad/brother',
                '  - /grandpa/dad/sister',
              ]),
            );
          });
        });
      });

      group('relative', () {
        test('returns same result as findNodeOrNull', () {
          final a = me.findNode('../me/child');
          final b = me.findNodeOrNull('../me/child');
          expect(a, same(b));
          expect(a, isNotNull);
        });

        test('throws when node is not found', () {
          var messages = <String>[];
          try {
            me.findNode('../me/unknown');
          } catch (e) {
            messages = ((e as dynamic).message as String).split('\n');
          }

          expect(
            messages,
            containsAll([
              'Could not find node "../me/unknown"',
              '',
              'Possible paths:',
              '  - ../me',
              '  - ../me/child',
              '  - ../me/child/grandchild',
            ]),
          );
        });
      });
    });

    group('findNodeOrNull(path)', () {
      group('relative', () {
        test('throws when path is just ...', () {
          var message = <String>[];
          try {
            me.findNodeOrNull('...');
          } catch (e) {
            message = (e as dynamic).message.toString().trim().split('\n');
          }

          expect(message, [
            'Path "..." must be followed by at least one segment',
          ]);
        });

        test('returns self if path is empty', () {
          expect(me.findNodeOrNull(''), same(me));
        });
        test('searches from self when path starts with .', () {
          expect(me.findNodeOrNull('.'), same(me));
          expect(me.findNodeOrNull('./child'), same(child));
          expect(me.findNodeOrNull('./child/grandchild'), same(grandchild));
        });

        test('searches from parent when path is ..', () {
          expect(me.findNodeOrNull('..'), same(dad));
          expect(me.findNodeOrNull('../me'), same(me));
          expect(me.findNodeOrNull('../me/child'), same(child));
          expect(me.findNodeOrNull('../me/child/grandchild'), same(grandchild));
        });

        test('searches from ancestor when path starts with ...', () {
          expect(me.findNodeOrNull('.../me'), same(me));
          expect(me.findNodeOrNull('.../me/child'), same(child));
          expect(
            me.findNodeOrNull('.../me/child/grandchild'),
            same(grandchild),
          );
          expect(me.findNodeOrNull('.../grandpa/dad'), same(dad));
        });

        test('allows to combine multiple .. and . operators', () {
          expect(me.findNodeOrNull('../..'), same(grandpa));
          expect(me.findNodeOrNull('../../dad'), same(dad));
          expect(me.findNodeOrNull('../../dad/me/child'), same(child));
        });
      });

      group('absolute', () {
        test('returns root if path starts with /', () {
          expect(me.findNodeOrNull('/'), same(root));
        });
        test('searches from root when path starts with /', () {
          expect(me.findNodeOrNull('/grandpa'), same(grandpa));
          expect(me.findNodeOrNull('/grandpa/dad/me/child'), same(child));
          expect(
            me.findNodeOrNull('/grandpa/dad/me/child/grandchild'),
            same(grandchild),
          );

          expect(me.findNodeOrNull('/dad/me/child/grandchild'), isNull);
        });

        test('skips a single segments when a * is found', () {
          expect(me.findNodeOrNull('/grandpa/**/child'), same(child));
          expect(me.findNodeOrNull('/grandpa/*/me/child'), same(child));
          expect(me.findNodeOrNull('/grandpa/dad/*/child'), same(child));
          expect(me.findNodeOrNull('/grandpa/*/*/child'), same(child));
          expect(me.findNodeOrNull('/grandpa/**/me'), same(me));
          expect(me.findNodeOrNull('/grandpa/**/me/child'), same(child));
          expect(me.findNodeOrNull('/**/me/child'), same(child));
        });
      });
    });

    group('findNode(path) with an absolute path', () {
      test('works from the root', () {
        expect(root.findNode('/grandpa'), same(grandpa));
        expect(root.findNode('/grandpa/dad/me'), same(me));
      });

      test('finds nodes in other branches', () {
        expect(me.findNode('/grandpa/dad/brother'), same(brother));
        expect(brother.findNode('/grandpa/dad/me/child'), same(child));
      });

      test('returns null or throws at the root when nothing is found', () {
        expect(root.findNodeOrNull('/unknown'), isNull);
        expect(root.findNodeOrNull('/*'), isNull);
        expect(
          () => root.findNode('/unknown'),
          throwsA(
            isA<Exception>().having(
              (e) => '$e',
              'message',
              allOf(
                contains('Could not find node "/unknown"'),
                contains('  - /grandpa/dad/me'),
              ),
            ),
          ),
        );
      });
    });

    group('previousSibling, nextSibling', () {
      late final Tree<ExampleData> tree;

      setUpAll(() {
        tree = Tree<ExampleData>(
          data: ExampleData({}),
          key: 'root',
          children: [
            Tree<ExampleData>(key: 'child0', data: ExampleData({})),
            Tree<ExampleData>(key: 'child1', data: ExampleData({})),
            Tree<ExampleData>(key: 'child2', data: ExampleData({})),
          ],
        );
      });

      test('should return previous sibling', () {
        expect(tree.children.elementAt(0).previousSibling, isNull);
        expect(tree.children.elementAt(1).previousSibling?.key, 'child0');
        expect(tree.children.elementAt(2).previousSibling?.key, 'child1');
      });

      test('should return next sibling', () {
        expect(tree.children.elementAt(0).nextSibling?.key, 'child1');
        expect(tree.children.elementAt(1).nextSibling?.key, 'child2');
        expect(tree.children.elementAt(2).nextSibling, isNull);
      });

      test('should return null when the node has no parent', () {
        expect(tree.nextSibling, isNull);
        expect(tree.previousSibling, isNull);
      });
    });

    group('query cache', () {
      test('keeps working when many distinct queries are used', () {
        // Exceed the internal cache limit with distinct queries
        for (var i = 0; i < 600; i++) {
          expect(me.getOrNull<int>('.#notExisting$i'), isNull);
        }

        // Repeated queries are served from the cache
        expect(me.getOrNull<String>('.#me'), 'me');
        expect(me.getOrNull<String>('.#me'), 'me');
      });
    });

    group('get', () {
      group('throws', () {
        group('when node is not found', () {
          test('with a node and a field', () {
            var message = <String>[];
            try {
              me.get<String>('wrong/node#field');
            } catch (e) {
              message = (e as dynamic).message.toString().trim().split('\n');
            }

            expect(message, [
              'Cannot find node "wrong/node":',
              '',
              'Available nodes:',
              '  - child',
              '  - child/grandchild',
              '  - me',
              '  - me/child',
              '  - me/child/grandchild',
              '  - brother',
              '  - sister',
              '  - dad',
              '  - dad/me',
              '  - dad/me/child',
              '  - dad/me/child/grandchild',
              '  - dad/brother',
              '  - dad/sister',
              '  - grandpa',
              '  - grandpa/dad',
              '  - grandpa/dad/me',
              '  - grandpa/dad/me/child',
              '  - grandpa/dad/me/child/grandchild',
              '  - grandpa/dad/brother',
              '  - grandpa/dad/sister',
            ]);
          });

          test('with just a non existing field', () {
            var message = <String>[];
            try {
              me.get<String>('#wrongField');
            } catch (e) {
              message = (e as dynamic).message.toString().trim().split('\n');
            }

            expect(
              message,
              containsAll([
                'Cannot resolve query "#wrongField".',
                '',
                'Available paths:',
                '  - #me',
                '  - #hiMe',
                '  - #isAncestor',
                '  - #nums',
                '  - #nums/string',
                '  - #nums/int',
                '  - #nums/double',
                '  - #nums/true',
                '  - #nums/false',
                '  - #nums/null',
                '  - #node/.',
                '  - #node/key',
                '  - #node/originalKey',
                '  - #node/isReadOnly',
                '  - #node/childCount',
                '  - #node/siblingsCount',
                '  - #node/index',
                '  - #node/reverseIndex',
                '  - #node/path',
                '  - #node/pathSimple',
                '  - #node/isRoot',
                '  - #hiChild',
                '  - #hiGrandchild',
                '  - #hiDad',
                '  - #hiBrother',
                '  - #hiGrandpa',
                '  - #hiRoot',
              ]),
            );
          });

          test('with an existing node but not existing field', () {
            var message = <String>[];
            try {
              me.get<String>('../../dad#wrongField');
            } catch (e) {
              message = (e as dynamic).message.toString().trim().split('\n');
            }

            expect(
              message,
              containsAll([
                'Cannot resolve query "../../dad#wrongField".',
                '',
                'Available paths:',
                '  - ../../dad#me',
                '  - ../../dad#hiMe',
                '  - ../../dad#isAncestor',
                '  - ../../dad#nums',
                '  - ../../dad#nums/string',
                '  - ../../dad#nums/int',
                '  - ../../dad#nums/double',
                '  - ../../dad#nums/true',
                '  - ../../dad#nums/false',
                '  - ../../dad#nums/null',
                '  - ../../dad#node/.',
                '  - ../../dad#node/key',
                '  - ../../dad#node/originalKey',
                '  - ../../dad#node/isReadOnly',
                '  - ../../dad#node/childCount',
                '  - ../../dad#node/siblingsCount',
                '  - ../../dad#node/index',
                '  - ../../dad#node/reverseIndex',
                '  - ../../dad#node/path',
                '  - ../../dad#node/pathSimple',
                '  - ../../dad#node/isRoot',
              ]),
            );
          });
        });

        test('when the node is not found', () {
          var message = <String>[];
          try {
            me.get<String>('wrongNode#x/y/z');
          } catch (e) {
            message = (e as dynamic).message.toString().trim().split('\n');
          }

          expect(
            message,
            containsAll([
              'Cannot find node "wrongNode":',
              '',
              'Available nodes:',
              '  - child',
              '  - child/grandchild',
              '  - me',
              '  - me/child',
              '  - me/child/grandchild',
              '  - brother',
              '  - sister',
              '  - dad',
              '  - dad/me',
              '  - dad/me/child',
              '  - dad/me/child/grandchild',
              '  - dad/brother',
              '  - dad/sister',
              '  - grandpa',
              '  - grandpa/dad',
              '  - grandpa/dad/me',
              '  - grandpa/dad/me/child',
              '  - grandpa/dad/me/child/grandchild',
              '  - grandpa/dad/brother',
              '  - grandpa/dad/sister',
            ]),
          );
        });
      });

      group('returns data from', () {
        group('nodes directly', () {
          test('using ./', () {
            expect(me.get<String>('./#hiMe'), 'Hi from me.');

            expect(me.get<int>('./#nums/int'), 42);
            expect(me.get<double>('./#nums/double'), 3.14159);
            expect(me.get<bool>('./#nums/true'), isTrue);
            expect(me.get<bool>('./#nums/false'), isFalse);
          });

          group('parent node', () {
            test('using ../', () {
              expect(me.get<String>('../#hiDad'), 'Hi from dad.');

              expect(me.get<int>('../#nums/int'), 42);
              expect(me.get<double>('../#nums/double'), 3.14159);
              expect(me.get<bool>('../#nums/true'), isTrue);
              expect(me.get<bool>('../#nums/false'), isFalse);
            });
          });

          group('self or any ancestors', () {
            test('using no operator', () {
              expect(me.get<String>('#hiRoot'), 'Hi from root.');
              expect(me.get<String>('#hiGrandpa'), 'Hi from grandpa.');
              expect(me.get<String>('#hiDad'), 'Hi from dad.');
              expect(me.get<String>('#hiMe'), 'Hi from me.');

              expect(me.get<int>('#nums/int'), 42);
              expect(me.get<double>('#nums/double'), 3.14159);
              expect(me.get<bool>('#nums/true'), isTrue);
              expect(me.get<bool>('#nums/false'), isFalse);
            });
          });
        });

        group('child nodes', () {
          group('i.e. from own child nodes', () {
            test('using ./child', () {
              expect(me.get<String>('./child#hiChild'), 'Hi from child.');

              expect(me.get<int>('./child#nums/int'), 42);
              expect(me.get<double>('./child#nums/double'), 3.14159);
              expect(me.get<bool>('./child#nums/true'), isTrue);
              expect(me.get<bool>('./child#nums/false'), isFalse);
            });

            test('using ./child/grandchild', () {
              expect(
                me.get<String>('./child/grandchild#hiGrandchild'),
                'Hi from grandchild.',
              );

              expect(me.get<int>('./child/grandchild#nums/int'), 42);
              expect(me.get<double>('./child/grandchild#nums/double'), 3.14159);
              expect(me.get<bool>('./child/grandchild#nums/true'), isTrue);
              expect(me.get<bool>('./child/grandchild#nums/false'), isFalse);
            });
          });
        });

        group('the node itself', () {
          group('using node', () {
            test('node/key', () {
              expect(me.get<String>('./#node/key'), 'me');
            });
            test('node/childCount', () {
              expect(me.get<int>('./#node/childCount'), 1);
              expect(dad.get<int>('./#node/childCount'), 3);
            });
            test('node/index', () {
              expect(me.get<int>('./#node/index'), 0);
              expect(brother.get<int>('./#node/index'), 1);
              expect(sister.get<int>('./#node/index'), 2);
              expect(root.get<int>('./#node/index'), 0);
            });
            test('node/siblingsCount', () {
              expect(me.get<int>('./#node/siblingsCount'), 3);
              expect(brother.get<int>('./#node/siblingsCount'), 3);
              expect(sister.get<int>('./#node/siblingsCount'), 3);
              expect(root.get<int>('./#node/siblingsCount'), 1);
            });
            test('node/reverseIndex', () {
              expect(me.get<int>('./#node/reverseIndex'), 2);
              expect(brother.get<int>('./#node/reverseIndex'), 1);
              expect(sister.get<int>('./#node/reverseIndex'), 0);
              expect(root.get<int>('./#node/reverseIndex'), 0);
            });
            test('node/path', () {
              expect(me.get<String>('./#node/path'), '/grandpa/dad/me');
              expect(
                brother.get<String>('./#node/path'),
                '/grandpa/dad/brother',
              );
              expect(sister.get<String>('./#node/path'), '/grandpa/dad/sister');
              expect(root.get<String>('./#node/path'), '/');
            });
            test('node/pathSimple', () {
              me.key = 'me89';
              brother.key = 'brother_90';

              expect(me.get<String>('./#node/pathSimple'), '/grandpa/dad/me');
              expect(
                brother.get<String>('./#node/pathSimple'),
                '/grandpa/dad/brother',
              );
              expect(
                sister.get<String>('./#node/pathSimple'),
                '/grandpa/dad/sister',
              );
              expect(root.get<String>('./#node/pathSimple'), '/');
            });
            test('node/isRoot', () {
              expect(root.get<bool>('./#node/isRoot'), isTrue);
              expect(sister.get<bool>('./#node/isRoot'), isFalse);
            });
          });
        });
      });
    });

    group('getOrNull, get', () {
      group('returns null', () {
        test('when the node is not found', () {
          expect(me.getOrNull<String>('..#wrong'), isNull);
          expect(me.getOrNull<String>('..#me'), 'dad');
        });
        test('when the json path is not found', () {});
      });
      group('returns data from', () {
        group('nodes directly', () {
          test('using ./', () {
            expect(me.getOrNull<String>('./#hiRoot'), isNull);
            expect(me.getOrNull<String>('./#hiGrandpa'), isNull);
            expect(me.getOrNull<String>('./#hiDad'), isNull);
            expect(me.getOrNull<String>('./#hiMe'), 'Hi from me.');

            expect(me.getOrNull<int>('./#nums/int'), 42);
            expect(me.getOrNull<double>('./#nums/double'), 3.14159);
            expect(me.getOrNull<bool>('./#nums/true'), isTrue);
            expect(me.getOrNull<bool>('./#nums/false'), isFalse);
          });

          group('parent node', () {
            test('using ../', () {
              expect(me.getOrNull<String>('../#hiMe'), isNull);

              expect(me.getOrNull<String>('../#hiRoot'), isNull);
              expect(me.getOrNull<String>('../#hiGrandpa'), isNull);
              expect(me.getOrNull<String>('../#hiDad'), 'Hi from dad.');

              expect(me.getOrNull<int>('../#nums/int'), 42);
              expect(me.getOrNull<double>('../#nums/double'), 3.14159);
              expect(me.getOrNull<bool>('../#nums/true'), isTrue);
              expect(me.getOrNull<bool>('../#nums/false'), isFalse);
            });
          });

          group('self or any ancestors', () {
            test('using no operator', () {
              expect(me.getOrNull<String>('#hiRoot'), 'Hi from root.');
              expect(me.getOrNull<String>('#hiGrandpa'), 'Hi from grandpa.');
              expect(me.getOrNull<String>('#hiDad'), 'Hi from dad.');
              expect(me.getOrNull<String>('#hiMe'), 'Hi from me.');

              expect(me.getOrNull<int>('#nums/int'), 42);
              expect(me.getOrNull<double>('#nums/double'), 3.14159);
              expect(me.getOrNull<bool>('#nums/true'), isTrue);
              expect(me.getOrNull<bool>('#nums/false'), isFalse);
            });
          });
        });

        group('child nodes', () {
          group('i.e. from own child nodes', () {
            test('using ./child', () {
              expect(me.getOrNull<String>('./child#hiGrandchild'), isNull);
              expect(me.getOrNull<String>('./child#hiChild'), 'Hi from child.');
              expect(me.getOrNull<String>('./child#hiRoot'), isNull);
              expect(me.getOrNull<String>('./child#hiGrandpa'), isNull);
              expect(me.getOrNull<String>('./child#hiDad'), isNull);
              expect(me.getOrNull<String>('./child#hiMe'), isNull);

              expect(me.getOrNull<int>('./child#nums/int'), 42);
              expect(me.getOrNull<double>('./child#nums/double'), 3.14159);
              expect(me.getOrNull<bool>('./child#nums/true'), isTrue);
              expect(me.getOrNull<bool>('./child#nums/false'), isFalse);
            });

            test('using ./child/grandchild', () {
              expect(
                me.getOrNull<String>('./child/grandchild#hiGrandchild'),
                'Hi from grandchild.',
              );

              expect(
                me.getOrNull<String>('./child/grandchild#hiChild'),
                isNull,
              );
              expect(me.getOrNull<String>('./child/grandchild#hiRoot'), isNull);
              expect(
                me.getOrNull<String>('./child/grandchild#hiGrandpa'),
                isNull,
              );
              expect(me.getOrNull<String>('./child/grandchild#hiDad'), isNull);
              expect(me.getOrNull<String>('./child/grandchild#hiMe'), isNull);

              expect(me.getOrNull<int>('./child/grandchild#nums/int'), 42);
              expect(
                me.getOrNull<double>('./child/grandchild#nums/double'),
                3.14159,
              );
              expect(
                me.getOrNull<bool>('./child/grandchild#nums/true'),
                isTrue,
              );
              expect(
                me.getOrNull<bool>('./child/grandchild#nums/false'),
                isFalse,
              );
            });
          });
        });

        group('the node itself', () {
          group('using node', () {
            test('node/key', () {
              expect(me.getOrNull<String>('./#node/key'), 'me');
            });
            test('node/childCount', () {
              expect(me.getOrNull<int>('./#node/childCount'), 1);
              expect(dad.getOrNull<int>('./#node/childCount'), 3);
            });
            test('node/index', () {
              expect(me.getOrNull<int>('./#node/index'), 0);
              expect(brother.getOrNull<int>('./#node/index'), 1);
              expect(sister.getOrNull<int>('./#node/index'), 2);
              expect(root.getOrNull<int>('./#node/index'), 0);
            });
            test('node/siblingsCount', () {
              expect(me.getOrNull<int>('./#node/siblingsCount'), 3);
              expect(brother.getOrNull<int>('./#node/siblingsCount'), 3);
              expect(sister.getOrNull<int>('./#node/siblingsCount'), 3);
              expect(root.getOrNull<int>('./#node/siblingsCount'), 1);
            });
            test('node/reverseIndex', () {
              expect(me.getOrNull<int>('./#node/reverseIndex'), 2);
              expect(brother.getOrNull<int>('./#node/reverseIndex'), 1);
              expect(sister.getOrNull<int>('./#node/reverseIndex'), 0);
              expect(root.getOrNull<int>('./#node/reverseIndex'), 0);
            });
            test('node/path', () {
              expect(me.getOrNull<String>('./#node/path'), '/grandpa/dad/me');
              expect(
                brother.getOrNull<String>('./#node/path'),
                '/grandpa/dad/brother',
              );
              expect(
                sister.getOrNull<String>('./#node/path'),
                '/grandpa/dad/sister',
              );
              expect(root.getOrNull<String>('./#node/path'), '/');
            });
            test('node/pathSimple', () {
              me.key = 'me89';
              brother.key = 'brother_90';

              expect(
                me.getOrNull<String>('./#node/pathSimple'),
                '/grandpa/dad/me',
              );
              expect(
                brother.getOrNull<String>('./#node/pathSimple'),
                '/grandpa/dad/brother',
              );
              expect(
                sister.getOrNull<String>('./#node/pathSimple'),
                '/grandpa/dad/sister',
              );
              expect(root.getOrNull<String>('./#node/pathSimple'), '/');
            });
            test('node/isRoot', () {
              expect(root.getOrNull<bool>('./#node/isRoot'), isTrue);
              expect(sister.getOrNull<bool>('./#node/isRoot'), isFalse);
            });
          });
        });
      });
    });

    group('set(key, value)', () {
      test('writes data into the tree', () {
        me.set('../#', {'hello': 'world'});
        expect(dad.data.data, {'hello': 'world'});

        me.set('./#', {'new': 'object'});
        expect(me.data.data, {'new': 'object'});

        me.set('./#/new', 'newValue');
        expect(me.data.data, {'new': 'newValue'});

        me.set('./#/num', 10, extend: true);
        expect(me.data.data, {'new': 'newValue', 'num': 10});

        me.set('./#/num', 11);
        expect(me.data.data, {'new': 'newValue', 'num': 11});

        me.set('/#/num', 11, extend: true);
        expect(root.get<int>('#num'), 11);
        expect(me.get<int>('/#num'), 11);
      });

      test('writes also non JSON compatible data', () {
        me.set('#nonJson', DateTime(2024, 1, 1), extend: true);
        expect(me.get<DateTime>('#nonJson'), DateTime(2024, 1, 1));
      });
    });

    group('remove(key)', () {
      group('removes data from the tree', () {
        test('complete element from parent', () {
          me.set('../#', {'hello': 'world'});
          expect(dad.data.data, {'hello': 'world'});
          me.remove('../#');
          expect(dad.data.data, Json());
        });

        test('complete element from self', () {
          me.set('./#', {'new': 'object'});
          expect(me.data.data, {'new': 'object'});
          me.remove('./#');
          expect(me.data.data, Json());
        });

        test('single property', () {
          me.set('#prop/child0', 'hi', extend: true);
          me.set('#prop/child1', 'ho', extend: true);
          expect(me.get<Json>('#prop'), {'child0': 'hi', 'child1': 'ho'});
          me.remove('./#prop/child0');
          expect(me.get<Json>('#prop'), {'child1': 'ho'});
        });
      });

      test('writes also non JSON compatible data', () {
        me.set('#nonJson', DateTime(2024, 1, 1), extend: true);
        expect(me.get<DateTime>('#nonJson'), DateTime(2024, 1, 1));
      });
    });

    group('getWithOriginOrNull(query)', () {
      test('returns an own value with the node itself', () {
        final result = me.getWithOriginOrNull<String>('#hiMe')!;
        expect(result.value, 'Hi from me.');
        expect(result.origin, same(me));
      });

      test('returns an inherited value with the ancestor it is from', () {
        final result = me.getWithOriginOrNull<String>('#hiRoot')!;
        expect(result.value, 'Hi from root.');
        expect(result.origin, same(root));
      });

      test('returns the child a value is from', () {
        final result = dad.getWithOriginOrNull<String>('me#hiMe')!;
        expect(result.origin, same(me));
      });

      test('returns node info', () {
        final result = me.getWithOriginOrNull<String>('#node/key')!;
        expect(result.value, 'me');
      });

      test('returns null when nothing is found', () {
        expect(me.getWithOriginOrNull<String>('#unknown'), isNull);
        expect(me.getWithOriginOrNull<String>('./#hiRoot'), isNull);
      });
    });

    group('insertChild(index, child)', () {
      List<String> keys() => dad.children.map((e) => e.key).toList();

      test('inserts a new child at the position', () {
        final other = Tree<ExampleData>(key: 'new', data: ExampleData({}));
        dad.insertChild(1, other);
        expect(keys(), ['me', 'new', 'brother', 'sister']);
        expect(other.parent, same(dad));
      });

      test('moves an existing child to the position', () {
        dad.insertChild(2, me);
        expect(keys(), ['brother', 'sister', 'me']);
        dad.insertChild(0, me);
        expect(keys(), ['me', 'brother', 'sister']);
      });

      test('takes a child from another parent', () {
        dad.insertChild(0, child);
        expect(keys(), ['child', 'me', 'brother', 'sister']);
        expect(me.children, isEmpty);
      });

      test('throws when the position does not exist', () {
        final other = Tree<ExampleData>(key: 'new', data: ExampleData({}));
        expect(() => dad.insertChild(4, other), throwsRangeError);
        expect(() => dad.insertChild(3, me), throwsRangeError);
        expect(() => dad.insertChild(-1, me), throwsRangeError);
        expect(keys(), ['me', 'brother', 'sister']);
      });

      test('throws when the child is the node itself or above it', () {
        expect(() => me.insertChild(0, dad), throwsArgumentError);
        expect(() => me.insertChild(0, me), throwsArgumentError);
        expect(dad.parent, same(grandpa));
        expect(keys(), ['me', 'brother', 'sister']);
      });
    });

    group('a node above another one', () {
      test('cannot become its child with addChildren(children)', () {
        expect(() => child.addChildren([grandpa]), throwsArgumentError);
        expect(grandpa.parent, same(root));
        expect(child.children.map((e) => e.key), ['grandchild']);
      });

      test('cannot get it, or itself, as its parent', () {
        expect(() => dad.parent = child, throwsArgumentError);
        expect(() => dad.parent = dad, throwsArgumentError);
        expect(dad.parent, same(grandpa));
      });

      test('cannot be a child of a node that is created below it', () {
        Tree<ExampleData> create(
          Tree<ExampleData> parent,
          Tree<ExampleData> c,
        ) => Tree<ExampleData>(
          key: 'new',
          parent: parent,
          data: ExampleData({}),
          children: [c],
        );

        expect(() => create(me, dad), throwsArgumentError);
        expect(() => create(brother, brother), throwsArgumentError);
        expect(dad.parent, same(grandpa));
        expect(brother.parent, same(dad));
        expect(brother.children, isEmpty);
      });
    });

    group('a node created with children', () {
      test('tells the listeners of a child its new parent and place', () {
        final heard = <String>[];
        void listener(TreeChange<ExampleData> change) => heard.add('$change');
        sister.addListener(listener);

        Tree<ExampleData>(
          key: 'other',
          data: ExampleData({}),
          children: [brother, sister],
        );

        expect(heard, ['/grandpa/dad: - sister at 1', '/: + sister at 1']);
        sister.removeListener(listener);
      });
    });

    group('addListener(listener), removeListener(listener)', () {
      test('start and stop the reports of changes', () {
        final changes = <TreeChange<ExampleData>>[];
        root.addListener(changes.add);
        me.set('#me', 'you');
        expect(changes.single.node, same(me));

        root
          ..removeListener(changes.add)
          ..removeListener(changes.add);
        me.set('#me', 'me');
        expect(changes, hasLength(1));
      });
    });

    group('setReadOnly', () {
      group('with recursive = true', () {
        test('sets all children to readonly', () {
          // Before
          expect(root.isReadOnly, isFalse);
          expect(child.isReadOnly, isFalse);
          expect(grandchild.isReadOnly, isFalse);

          // Act
          root.setReadOnly(true, recursive: true);

          // After
          expect(root.isReadOnly, isTrue);
          expect(child.isReadOnly, isTrue);
          expect(grandchild.isReadOnly, isTrue);
        });
      });

      test('with readOnly = false and recursive = true '
          'makes all children writable again', () {
        root
          ..setReadOnly(true, recursive: true)
          ..setReadOnly(false, recursive: true);
        expect(root.lsNodes().where((e) => e.isReadOnly), isEmpty);
      });

      group('with recursive false', () {
        test('sets only this node to readonly', () {
          // Before
          expect(root.isReadOnly, isFalse);
          expect(child.isReadOnly, isFalse);
          expect(grandchild.isReadOnly, isFalse);

          // Act
          root.setReadOnly(true, recursive: false);

          // After
          expect(root.isReadOnly, isTrue);
          expect(child.isReadOnly, isFalse);
          expect(grandchild.isReadOnly, isFalse);
        });
      });

      group('makes all write operations throw', () {
        test('when trying to set parent', () {
          root.setReadOnly(true, recursive: true);

          var message = <String>[];
          try {
            child.parent = null;
          } catch (e) {
            message = (e as dynamic).message.toString().trim().split('\n');
          }

          expect(message, ['Tree node "child" is readonly']);
        });

        test('when trying to set data', () {
          root.setReadOnly(true, recursive: true);

          var message = <String>[];
          try {
            root.set<int>('.int', 123);
          } catch (e) {
            message = (e as dynamic).message.toString().trim().split('\n');
          }

          expect(message, ['Tree node "root" is readonly']);
        });

        test('when the query addresses a readonly node', () {
          dad.isReadOnly = true;
          final throwsReadonly = throwsA(
            isA<Exception>().having(
              (e) => '$e',
              'message',
              contains('Tree node "dad" is readonly'),
            ),
          );
          expect(() => me.set('../#isAncestor', true), throwsReadonly);
          expect(() => me.remove('../#isAncestor'), throwsReadonly);
        });
      });
    });

    group('toJson', () {
      test(
        'returns identical tree after serialization and deserialization',
        () async {
          final json = root.toJson();
          await writeGolden('to_json.json', json);
        },
      );
    });

    group('fromJson', () {
      test('creates a tree from json identical to the original', () async {
        // Create json from original tree
        final json = root.toJson();
        final newTree = Tree<ExampleData>.fromJson(json);

        // Check parents
        expect(newTree.parent, isNull);
        for (final child in newTree.children) {
          expect(child.parent, same(newTree));
          for (final grandChild in child.children) {
            expect(grandChild.parent, same(child));
          }
        }

        // Serialize back to json
        final json2 = newTree.toJson();

        // Write golden
        await writeGolden('from_json.json', json2);

        // Compare
        expect(json2, json);
      });
    });

    group('deepCopy', () {
      group('creates an identical copy of the tree', () {
        test('when tree is root', () {
          final copy = root.deepCopy();

          // Check that the copy is not the same instance
          expect(copy, isNot(same(root)));

          // Check that the structure is identical
          expect(copy.key, root.key);
          expect(copy.data, root.data);
          expect(copy.children.length, root.children.length);

          final originalChild = root.children.first;
          final copiedChild = copy.children.first;

          expect(copiedChild, isNot(same(originalChild)));
          expect(copiedChild.key, originalChild.key);
          expect(copiedChild.data, originalChild.data);
          expect(copiedChild.parent, copy);

          expect(root.toJson(), copy.toJson());
        });

        test('when tree is not a root', () {
          final copy = me.deepCopy();

          // Check that the copy is not the same instance
          expect(copy, isNot(same(me)));

          // Check that the structure is identical
          expect(copy.key, me.key);
          expect(copy.data, me.data);
          expect(copy.children.length, me.children.length);

          final originalChild = me.children.first;
          final copiedChild = copy.children.first;

          expect(copiedChild, isNot(same(originalChild)));
          expect(copiedChild.key, originalChild.key);
          expect(copiedChild.data, originalChild.data);
          expect(copiedChild.parent, copy);
          expect(me.toJson(), copy.toJson());
        });

        group('with where given', () {
          test('copies only nodes that satisfy the condition', () {
            final copy = me.deepCopy(where: (node) => node.key == 'child');

            // Check that the copy is not the same instance
            expect(copy, isNot(same(me)));

            // Check that only the child node is copied
            expect(copy.key, me.key);
            expect(copy.data, me.data);
            expect(copy.children.length, 1);

            final copiedChild = copy.children.first;

            expect(copiedChild, isNot(same(child)));
            expect(copiedChild.key, child.key);
            expect(copiedChild.data, child.data);
            expect(copiedChild.parent, copy);
          });
        });
      });
    });

    group('flatCopy', () {
      test('without params', () {
        final copy = me.flatCopyWith();
        expect(copy.parent, isNull);
        expect(copy.children, isEmpty);
        expect(copy.data, me.data);
        expect(copy.key, me.key);
        expect(copy.isReadOnly, isFalse);
        expect(copy.originalKey, me.originalKey);
      });

      test('with data changed', () {
        final copy = me.flatCopyWith(data: ExampleData({'new': 'data'}));
        expect(copy.parent, isNull);
        expect(copy.children, isEmpty);
        expect(copy.data, {'new': 'data'});
        expect(copy.key, me.key);
        expect(copy.isReadOnly, isFalse);
        expect(copy.originalKey, me.originalKey);
      });

      test('with key changed', () {
        final copy = me.flatCopyWith(key: 'newKey');
        expect(copy.parent, isNull);
        expect(copy.children, isEmpty);
        expect(copy.data, me.data);
        expect(copy.key, 'newKey');
        expect(copy.isReadOnly, isFalse);
        expect(copy.originalKey, me.originalKey);
      });

      test('with isReadOnly true', () {
        me.isReadOnly = true;
        final copy = me.flatCopyWith();
        expect(copy.parent, isNull);
        expect(copy.children, isEmpty);
        expect(copy.data, me.data);
        expect(copy.key, me.key);
        expect(copy.isReadOnly, isFalse);
        expect(copy.originalKey, me.originalKey);
      });

      test('with children changed', () {
        final copy = me.flatCopyWith(children: [child]);
        expect(copy.parent, isNull);
        expect(copy.data, me.data);
        expect(copy.key, me.key);
        expect(copy.isReadOnly, isFalse);
        expect(copy.originalKey, me.originalKey);

        expect(copy.children.length, 1);
        final copiedChild = copy.children.first;
        expect(copiedChild, isNot(same(child)));
        expect(copiedChild.key, child.key);
        expect(copiedChild.data, child.data);
      });
    });

    group('lsNodes', () {
      test('returns all nodes in the tree', () {
        expect(root.lsNodes(), [
          root,
          grandpa,
          dad,
          me,
          child,
          grandchild,
          brother,
          sister,
        ]);
        expect(me.lsNodes(), [me, child, grandchild]);
      });
    });

    group('lsNodesWhere', () {
      test('returns all nodes matching the given condition', () {
        expect(root.lsNodesWhere((node) => node.key.startsWith('g')), [
          grandpa,
          grandchild,
        ]);

        expect(me.lsNodesWhere((node) => node.key.contains('h')), [
          child,
          grandchild,
        ]);
      });

      test('returns all nodes when the condition is null', () {
        expect(root.lsNodesWhere(null), root.lsNodes());
        expect(me.lsNodesWhere(null), [me, child, grandchild]);
      });
    });

    group('make sure children have unique node names', () {
      late Tree<ExampleData> parent;
      late Tree<ExampleData> child0;
      late Tree<ExampleData> child1;
      late Tree<ExampleData> child2;

      final ev = ExampleData.example();

      setUp(() {
        parent = Tree<ExampleData>(key: 'parent', data: ExampleData.example());

        child0 = Tree<ExampleData>(key: 'child', data: ev);
        child1 = Tree<ExampleData>(key: 'child', data: ev);
        child2 = Tree<ExampleData>(key: 'child', data: ev);
      });

      group('auto correct when nodes have not unique names', () {
        group('when nodes are provided via', () {
          test('constructor', () {
            parent = Tree<ExampleData>(
              key: 'name',
              data: ev,
              children: [child0, child1, child2],
            );
            expect(parent.children.elementAt(0).key, 'child0');
            expect(parent.children.elementAt(1).key, 'child1');
            expect(parent.children.elementAt(2).key, 'child2');
          });

          test('via addChildren', () {
            parent.addChildren([child0]);
            expect(parent.children.elementAt(0).key, 'child');

            parent.addChildren([child1]);
            expect(parent.children.elementAt(0).key, 'child0');
            expect(parent.children.elementAt(1).key, 'child1');

            parent.addChildren([child2]);
            expect(parent.children.elementAt(0).key, 'child0');
            expect(parent.children.elementAt(1).key, 'child1');
            expect(parent.children.elementAt(2).key, 'child2');
          });

          test('via setParent', () {
            expect(parent.children.isEmpty, isTrue);

            child0.parent = parent;
            child1.parent = parent;
            child2.parent = parent;

            expect(parent.children.elementAt(0).key, 'child0');
            expect(parent.children.elementAt(1).key, 'child1');
            expect(parent.children.elementAt(2).key, 'child2');
          });
        });

        test('sibling nodes with same name are renamed', () {
          final parent = Tree<ExampleData>(key: 'parent', data: ev);
          final child1 = Tree<ExampleData>(key: 'child', data: ev);
          final child2 = Tree<ExampleData>(key: 'child', data: ev);

          parent.addChildren([child1, child2]);

          expect(parent.children.elementAt(0).key, 'child0');
          expect(parent.children.elementAt(1).key, 'child1');
        });

        test('multiple sibling nodes with same name are renamed', () {
          final parent = Tree<ExampleData>(key: 'parent', data: ev);
          final child1 = Tree<ExampleData>(key: 'child', data: ev);
          final child2 = Tree<ExampleData>(key: 'child', data: ev);
          final child3 = Tree<ExampleData>(key: 'child', data: ev);

          parent.addChildren([child1, child2, child3]);

          expect(parent.children.elementAt(0).key, 'child0');
          expect(parent.children.elementAt(1).key, 'child1');
          expect(parent.children.elementAt(2).key, 'child2');
        });
      });

      group('addChildren', () {
        test('moves an existing child to the end', () {
          parent.addChildren([child0, child1]);

          parent.addChildren([child0]);

          expect(parent.children.elementAt(0), same(child1));
          expect(parent.children.elementAt(1), same(child0));
          expect(parent.children.elementAt(0).key, 'child0');
          expect(parent.children.elementAt(1).key, 'child1');
        });

        test('moves a child from another parent', () {
          final other = Tree<ExampleData>(key: 'other', data: ev);
          other.addChildren([child0]);
          expect(other.children, [child0]);

          parent.addChildren([child0]);

          expect(other.children, isEmpty);
          expect(child0.parent, same(parent));
          expect(parent.children, [child0]);
        });

        test('throws when a child is readonly', () {
          child0.isReadOnly = true;

          var messages = <String>[];
          try {
            parent.addChildren([child0]);
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['Tree node "child" is readonly']);
        });

        test('makes keys unique when a later child is readonly', () {
          parent.addChildren([child0]);
          expect(child0.key, 'child');

          child2.isReadOnly = true;

          var messages = <String>[];
          try {
            parent.addChildren([child1, child2]);
          } catch (e) {
            messages = [(e as dynamic).message as String];
          }

          expect(messages, ['Tree node "child" is readonly']);

          // The child attached before the throw got a unique key
          expect(child0.key, 'child0');
          expect(child1.key, 'child1');
        });
      });
    });

    group('ancestors', () {
      test('returns a list of all ancestors', () {
        expect(me.ancestors(), [dad, grandpa, root]);
        expect(me.ancestors(includeSelf: true), [me, dad, grandpa, root]);
        expect(me.ancestors(includeRoot: false), [dad, grandpa]);
        expect(me.ancestors(startAtRoot: true), [root, grandpa, dad]);
        expect(
          me.ancestors(
            startAtRoot: true,
            includeRoot: false,
            includeSelf: true,
          ),
          [grandpa, dad, me],
        );
      });
    });

    group('set key, get key', () {
      test('allows to set and get the key', () {
        expect(me.key, 'me');
        me.key = 'newMe';
        expect(me.key, 'newMe');
      });

      test('recalculates keys correctly', () {
        expect(me.key, 'me');
        expect(sister.key, 'sister');

        sister.key = 'me';
        expect(me.key, 'me0');
        expect(sister.key, 'me1');
      });

      test('throws when setting an invalid key', () {
        var messages = <String>[];
        try {
          me.key = 'invalid-key';
        } catch (e) {
          messages = [(e as dynamic).message as String];
        }

        expect(messages, ['invalid-key is not a valid json identifier']);
      });

      test('throws when readonly is set', () {
        me.setReadOnly(true);

        var messages = <String>[];
        try {
          me.key = 'newKey';
        } catch (e) {
          messages = [(e as dynamic).message as String];
        }
        expect(messages, ['Tree node "me" is readonly']);
      });

      test('makes keys unique among siblings when setting key', () {
        final parent = Tree<ExampleData>(
          key: 'parent',
          data: ExampleData.example(),
        );

        final child1 = Tree<ExampleData>(
          key: 'child',
          data: ExampleData.example(),
        );
        final child2 = Tree<ExampleData>(
          key: 'child',
          data: ExampleData.example(),
        );

        parent.addChildren([child1, child2]);

        expect(child1.key, 'child0');
        expect(child2.key, 'child1');
      });
    });

    group('isRoot', () {
      test('returns true if the node is the root node', () {
        expect(root.isRoot, isTrue);
        expect(grandpa.isRoot, isFalse);
        expect(dad.isRoot, isFalse);
        expect(me.isRoot, isFalse);
        expect(child.isRoot, isFalse);
        expect(grandchild.isRoot, isFalse);
      });
    });

    group('set data', () {
      test('allows to set the data', () {
        me.data = ExampleData({'newKey': 'newValue'});

        expect(me.data, {'newKey': 'newValue'});
      });

      test('throws when readonly is set', () {
        me.setReadOnly(true);

        var messages = <String>[];
        try {
          me.data = ExampleData.example();
        } catch (e) {
          messages = [(e as dynamic).message as String];
        }
        expect(messages, ['Tree node "me" is readonly']);
      });
    });

    group('visit', () {
      group('visits all nodes in the tree', () {
        test('with topDown = true', () {
          final visitedKeys = <String>[];
          root.visit((node) => visitedKeys.add(node.key));

          expect(visitedKeys, [
            'root',
            'grandpa',
            'dad',
            'me',
            'child',
            'grandchild',
            'brother',
            'sister',
          ]);
        });

        test('with topDown = false', () {
          final visitedKeys = <String>[];
          root.visit((node) => visitedKeys.add(node.key), topDown: false);

          expect(visitedKeys, [
            'grandchild',
            'child',
            'me',
            'brother',
            'sister',
            'dad',
            'grandpa',
            'root',
          ]);
        });

        test('and only the nodes matching where when bottom up', () {
          final visitedKeys = <String>[];
          root.visit(
            (node) => visitedKeys.add(node.key),
            topDown: false,
            where: (node) => node.key.startsWith('grand'),
          );
          expect(visitedKeys, ['grandchild', 'grandpa']);
        });
      });

      group('with stopAfter', () {
        test('stops visiting when the callback returns false', () {
          final visitedKeys = <String>[];
          root.visit((node) {
            visitedKeys.add(node.key);
          }, stopAfter: (node) => node.key == 'dad');

          expect(visitedKeys, ['root', 'grandpa', 'dad']);
        });
      });

      group('with stopBefore', () {
        test('stops visiting when the callback returns false', () {
          final visitedKeys = <String>[];
          root.visit((node) {
            visitedKeys.add(node.key);
          }, stopBefore: (node) => node.key == 'dad');

          expect(visitedKeys, ['root', 'grandpa']);
        });
      });

      group('with where', () {
        test('only visits nodes matching the condition', () {
          final visitedKeys = <String>[];
          root.visit((node) {
            visitedKeys.add(node.key);
          }, where: (node) => node.key.contains('d'));

          expect(visitedKeys, ['grandpa', 'dad', 'child', 'grandchild']);
        });
      });
    });

    group('visitAsync', () {
      group('visits all nodes in the tree', () {
        test('with topDown = true', () async {
          final visitedKeys = <String>[];
          await root.visitAsync((node) async => visitedKeys.add(node.key));

          expect(visitedKeys, [
            'root',
            'grandpa',
            'dad',
            'me',
            'child',
            'grandchild',
            'brother',
            'sister',
          ]);
        });

        test('with topDown = false', () async {
          final visitedKeys = <String>[];
          await root.visitAsync(
            (node) async => visitedKeys.add(node.key),
            topDown: false,
          );

          expect(visitedKeys, [
            'grandchild',
            'child',
            'me',
            'brother',
            'sister',
            'dad',
            'grandpa',
            'root',
          ]);
        });
      });

      group('with stopAfter', () {
        test('stops visiting when the callback returns true', () async {
          final visitedKeys = <String>[];
          await root.visitAsync(
            (node) async => visitedKeys.add(node.key),
            stopAfter: (node) => node.key == 'dad',
          );

          expect(visitedKeys, ['root', 'grandpa', 'dad']);
        });
      });

      group('with stopBefore', () {
        test('stops visiting when the callback returns true', () async {
          final visitedKeys = <String>[];
          await root.visitAsync(
            (node) async => visitedKeys.add(node.key),
            stopBefore: (node) => node.key == 'dad',
          );

          expect(visitedKeys, ['root', 'grandpa']);
        });
      });

      group('with where', () {
        test('only visits nodes matching the condition', () async {
          final visitedKeys = <String>[];
          await root.visitAsync(
            (node) async => visitedKeys.add(node.key),
            where: (node) => node.key.contains('d'),
          );

          expect(visitedKeys, ['grandpa', 'dad', 'child', 'grandchild']);
        });
      });
    });

    group('visitFutureOr', () {
      group('visits all nodes in the tree', () {
        test('with a synchronous visitor', () {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) {
            visitedKeys.add(node.key);
          });

          expect(result, isNull);
          expect(visitedKeys, [
            'root',
            'grandpa',
            'dad',
            'me',
            'child',
            'grandchild',
            'brother',
            'sister',
          ]);
        });

        test('with an asynchronous visitor', () async {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) async {
            await Future<void>.delayed(Duration.zero);
            visitedKeys.add(node.key);
          });

          expect(result, isA<Future<void>>());
          await result;

          expect(visitedKeys, [
            'root',
            'grandpa',
            'dad',
            'me',
            'child',
            'grandchild',
            'brother',
            'sister',
          ]);
        });

        test('with a visitor that mixes sync and async results', () async {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) {
            if (node.key == 'dad') {
              return Future<void>.delayed(Duration.zero)
                  .then((_) => visitedKeys.add(node.key));
            }
            visitedKeys.add(node.key);
            return null;
          });

          expect(result, isA<Future<void>>());
          await result;

          expect(visitedKeys, [
            'root',
            'grandpa',
            'dad',
            'me',
            'child',
            'grandchild',
            'brother',
            'sister',
          ]);
        });
      });

      group('with stopAfter', () {
        test('stops visiting when the callback returns true', () async {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) async {
            visitedKeys.add(node.key);
          }, stopAfter: (node) => node.key == 'dad');

          await result;
          expect(visitedKeys, ['root', 'grandpa', 'dad']);
        });

        test('stops visiting with a synchronous visitor', () {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) {
            visitedKeys.add(node.key);
          }, stopAfter: (node) => node.key == 'dad');

          expect(result, isNull);
          expect(visitedKeys, ['root', 'grandpa', 'dad']);
        });
      });

      group('with stopBefore', () {
        test('stops visiting when the callback returns true', () async {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) async {
            visitedKeys.add(node.key);
          }, stopBefore: (node) => node.key == 'dad');

          await result;
          expect(visitedKeys, ['root', 'grandpa']);
        });
      });

      group('with where', () {
        test('only visits nodes matching the condition', () async {
          final visitedKeys = <String>[];
          final result = root.visitFutureOr((node) async {
            visitedKeys.add(node.key);
          }, where: (node) => node.key.contains('d'));

          await result;
          expect(visitedKeys, ['grandpa', 'dad', 'child', 'grandchild']);
        });
      });
    });

    group('parsed', () {
      test('works when a parse function is given', () {
        final tree = Tree<Json>(
          key: 'root',
          data: {'value': 42, 'key': 'hello'},
          parse: <P>(json) => TestData.fromJson(json) as P,
        );

        final parsed = tree.parsed<TestData>();
        expect(parsed.value, 42);
        expect(parsed.key, 'hello');
      });

      test('uses parent parse method if current has no', () {
        final parent = Tree<Json>(
          key: 'parent',
          data: {'value': 42, 'key': 'hello'},
          parse: <P>(json) => TestData.fromJson(json) as P,
        );

        final child = Tree<Json>(
          key: 'child',
          data: {'value': 43, 'key': 'world'}, // no parse method
          parent: parent,
        );

        final parsed = child.parsed<TestData>();
        expect(parsed.value, 43);
        expect(parsed.key, 'world');
      });

      test('throws when no parse function is given', () {
        var message = <String>[];
        try {
          final tree = Tree<Json>(
            key: 'root',
            data: {'value': 42, 'key': 'hello'}, // no parse method
          );

          tree.parsed<TestData>();
        } catch (e) {
          message = (e as dynamic).message.toString().trim().split('\n');
        }

        expect(message, ['No parse function provided.']);
      });

      test('throws when an parse function is given but it throws', () {
        var message = <String>[];
        try {
          final tree = Tree<Json>(
            key: 'root',
            data: {'value': 42, 'key': 'hello'},
            parse: <P>(json) => throw Exception('Parse error'),
          );

          tree.parsed<TestData>();
        } catch (e) {
          message = (e as dynamic).message.toString().trim().split('\n');
        }

        expect(message, [
          'Failed to parse data of node "root" to type TestData:',
          'Exception: Parse error',
        ]);
      });
    });

    group('lsNodesWhere', () {
      test('returns all nodes when the condition is null', () {
        expect(root.lsNodesWhere(null), root.lsNodes());
        expect(me.lsNodesWhere(null), [me, child, grandchild]);
      });
    });

    group('structure caches', () {
      group('path', () {
        test('returns / for the root and stays correct on repeated reads', () {
          expect(root.path, '/');
          expect(root.path, '/');
          expect(grandpa.path, '/grandpa');
          expect(me.path, '/grandpa/dad/me');
          expect(me.path, '/grandpa/dad/me');
        });

        test('updates when an ancestor is renamed', () {
          expect(me.path, '/grandpa/dad/me');
          grandpa.key = 'opa';
          expect(me.path, '/opa/dad/me');
          expect(grandchild.path, '/opa/dad/me/child/grandchild');
        });

        test('does not change when the root is renamed', () {
          expect(me.path, '/grandpa/dad/me');
          root.key = 'newRoot';
          expect(me.path, '/grandpa/dad/me');
        });

        test('updates when a subtree is moved to another parent', () {
          expect(child.path, '/grandpa/dad/me/child');
          me.parent = root;
          expect(me.path, '/me');
          expect(child.path, '/me/child');
          expect(grandchild.path, '/me/child/grandchild');
        });

        test('updates when a subtree is detached', () {
          expect(child.path, '/grandpa/dad/me/child');
          me.parent = null;
          expect(me.path, '/');
          expect(child.path, '/child');
          expect(grandchild.path, '/child/grandchild');
        });
      });

      group('childByKey', () {
        test('stays correct on repeated lookups and after renames', () {
          // First, second and third lookup take different paths
          // (linear scan, map build, map hit)
          expect(dad.childByKey('me'), same(me));
          expect(dad.childByKey('me'), same(me));
          expect(dad.childByKey('me'), same(me));
          expect(dad.childByKey('missing'), isNull);
          me.key = 'ich';
          expect(dad.childByKey('me'), isNull);
          expect(dad.childByKey('ich'), same(me));
          expect(dad.childByKey('ich'), same(me));
        });

        test('returns the first of several children with the same key', () {
          final a = Tree<Json>(key: 'a', data: {});
          final b = Tree<Json>(key: 'a', data: {});
          final c = Tree<Json>(key: 'b', data: {});
          final parent = Tree<Json>(key: 'p', data: {}, children: [a, b, c]);

          // The duplicate original keys were renamed
          expect(a.key, 'a0');
          expect(b.key, 'a1');

          // Renaming c to a0 creates a duplicate current key: the renamed
          // sibling keeps a0 because only original keys are made unique.
          c.key = 'a0';
          expect(a.key, 'a0');
          expect(c.key, 'a0');

          // The first child wins, both on the first lookup (linear scan)
          // and on repeated lookups (cached map)
          expect(parent.childByKey('a0'), same(a));
          expect(parent.childByKey('a0'), same(a));
          expect(parent.childByKey('a0'), same(a));
        });
      });

      group('addChildren', () {
        test('serves fresh values to code inside a lazy iterable', () {
          final p = Tree<Json>(key: 'p', data: {});

          // Warm the caches
          expect(p.hasChildWithKey('b'), isFalse);
          expect(p.hasChildWithKey('b'), isFalse);

          // The map callback for the second element runs after the first
          // element was attached and must observe it
          final b = Tree<Json>(key: 'b', data: {});
          final c = Tree<Json>(key: 'c', data: {});
          final seen = <bool>[];
          p.addChildren(
            [b, c].map((n) {
              seen.add(p.hasChildWithKey('b'));
              return n;
            }),
          );
          expect(seen, [false, true]);
        });
      });

      group('nextSibling, previousSibling', () {
        test('reflect reorderings done by addChildren', () {
          final c0 = Tree<Json>(key: 'c0', data: {});
          final c1 = Tree<Json>(key: 'c1', data: {});
          final c2 = Tree<Json>(key: 'c2', data: {});
          final parent = Tree<Json>(key: 'p', data: {}, children: [c0, c1, c2]);

          expect(c0.nextSibling, same(c1));
          expect(c1.previousSibling, same(c0));

          // Re-adding c0 moves it to the end: [c1, c2, c0]
          parent.addChildren([c0]);
          expect(c0.nextSibling, isNull);
          expect(c0.previousSibling, same(c2));
          expect(c1.previousSibling, isNull);
          expect(c2.nextSibling, same(c0));
        });

        test('stay correct for foreign children in partial failure states', () {
          final c1 = Tree<Json>(key: 'c1', data: {});
          final c2 = Tree<Json>(key: 'c2', data: {});
          final oldParent = Tree<Json>(key: 'p', data: {}, children: [c1, c2]);

          // The constructor adopts `adopted`, then throws on the readonly
          // node and leaves c2 attached to its old parent while it is also
          // listed in the failed node's children.
          final adopted = Tree<Json>(key: 'a', data: {});
          final ro = Tree<Json>(key: 'ro', data: {})..isReadOnly = true;
          expect(
            () => Tree<Json>(key: 't', data: {}, children: [adopted, ro, c2]),
            throwsException,
          );
          expect(adopted.parent?.key, 't');
          expect(c2.parent, same(oldParent));

          // Sibling lookups on the failed node's children must not poison
          // the sibling indices of c2 within its real parent
          expect(adopted.previousSibling, isNull);
          expect(c2.previousSibling, same(c1));
          expect(c2.nextSibling, isNull);
        });
      });

      group('findNode, childByPath', () {
        test('resolve fresh nodes after the tree changed', () {
          expect(root.findNode('grandpa/dad'), same(dad));
          expect(root.findNode('grandpa/dad'), same(dad));

          dad.key = 'father';
          expect(root.findNodeOrNull('grandpa/dad'), isNull);
          expect(root.findNode('grandpa/father'), same(dad));

          expect(me.childByPath('child/grandchild'), same(grandchild));
          grandchild.key = 'gc';
          expect(me.childByPathOrNull('child/grandchild'), isNull);
          expect(me.childByPath('child/gc'), same(grandchild));
        });

        test('keep working when many distinct paths are used', () {
          // Exceed the internal caches with distinct paths. 600 paths
          // overflow both the resolution caches and the segment cache.
          final children = List.generate(
            600,
            (i) => Tree<Json>(key: 'c$i', data: {'v': i}),
          );
          final wide = Tree<Json>(key: 'root', data: {}, children: children);

          for (var i = 0; i < 600; i++) {
            expect(wide.findNode('c$i'), same(children[i]));
            expect(wide.childByPath('c$i'), same(children[i]));
          }

          // Repeated lookups are still correct
          expect(wide.findNode('c0'), same(children[0]));
          expect(wide.childByPath('c0'), same(children[0]));
        });
      });

      group('deepCopy', () {
        test('renames surviving suffixed keys like the previous version', () {
          final a0 = Tree<Json>(key: 'a', data: {});
          final a1 = Tree<Json>(key: 'a', data: {});
          final a2 = Tree<Json>(key: 'a', data: {});
          final parent = Tree<Json>(key: 'p', data: {}, children: [a0, a1, a2]);
          expect(parent.children.map((e) => e.key), ['a0', 'a1', 'a2']);

          // Detaching a child does not re-uniquify the remaining keys
          a1.parent = null;
          expect(parent.children.map((e) => e.key), ['a0', 'a2']);

          // But a deep copy renames them
          final copy = parent.deepCopy();
          expect(copy.children.map((e) => e.key), ['a0', 'a1']);

          // The source stays untouched
          expect(parent.children.map((e) => e.key), ['a0', 'a2']);
        });
      });
    });
  });
}
