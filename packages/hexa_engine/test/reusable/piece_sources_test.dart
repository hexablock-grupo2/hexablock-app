import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variant.dart';
import '../support/scripted_random_source.dart';

void main() {
  group('FixedPieceSource', () {
    test('should_give_pieces_in_order_then_empty_when_source_is_fixed', () {
      // Arrange
      final source = FixedPieceSource(const [Pebble(1), Pebble(2)]);

      // Act
      final first = source.next();
      final second = source.next();
      final third = source.next();

      // Assert
      expect(first, const Optional.of(Pebble(1)));
      expect(second, const Optional.of(Pebble(2)));
      expect(third, const Optional<Pebble>.empty());
    });

    test('should_be_exhausted_when_the_last_piece_is_taken', () {
      // Arrange
      final source = FixedPieceSource(const [Pebble(1), Pebble(2)]);

      // Act
      final before = source.isExhausted();
      final first = source.next();
      final middle = source.isExhausted();
      final second = source.next();
      final after = source.isExhausted();

      // Assert
      expect([before, middle, after], [false, false, true]);
      expect([first.isPresent, second.isPresent], [true, true]);
    });

    test('should_be_exhausted_when_the_list_is_empty', () {
      // Arrange
      final source = FixedPieceSource<Pebble>(const []);

      // Act
      final exhausted = source.isExhausted();
      final next = source.next();

      // Assert
      expect(exhausted, isTrue);
      expect(next.isPresent, isFalse);
    });

    test('should_ignore_later_changes_when_the_source_list_is_modified', () {
      // Arrange
      final pieces = [const Pebble(1)];
      final source = FixedPieceSource(pieces);

      // Act
      pieces.add(const Pebble(2));

      // Assert
      expect(source.next().isPresent, isTrue);
      expect(source.isExhausted(), isTrue);
    });

    test('should_stay_empty_when_asked_again_after_the_end', () {
      // Arrange
      final source = FixedPieceSource(const [Pebble(1)]);
      expect(source.next().isPresent, isTrue);

      // Act
      final again = source.next();
      final third = source.next();

      // Assert
      expect(again.isPresent, isFalse);
      expect(third.isPresent, isFalse);
    });
  });

  group('RandomPieceSource', () {
    const candidates = [Pebble(10), Pebble(20), Pebble(30)];

    test(
      'should_draw_the_candidate_the_generator_picks_when_next_is_called',
      () {
        // Arrange
        final random = ScriptedRandomSource([2, 0, 1]);
        final source = RandomPieceSource(candidates, random);

        // Act
        final drawn = [source.next(), source.next(), source.next()];

        // Assert
        expect(drawn, [
          const Optional.of(Pebble(30)),
          const Optional.of(Pebble(10)),
          const Optional.of(Pebble(20)),
        ]);
        expect(random.requestedMaximums, [3, 3, 3]);
      },
    );

    test('should_only_draw_listed_candidates_when_source_is_random', () {
      // Arrange
      final factory = PebbleFactory(pieces: candidates);
      factory.createSession(42, DateTime.utc(2026, 12, 10));
      final source = RandomPieceSource(candidates, factory.lastRandom!);

      // Act
      final drawn = [
        for (var i = 0; i < 100; i++)
          switch (source.next()) {
            Present(:final value) => value,
            Empty() => fail('a random source never runs out'),
          },
      ];

      // Assert
      expect(drawn.every(candidates.contains), isTrue);
      expect(drawn.toSet(), candidates.toSet());
    });

    test(
      'should_come_out_more_often_when_a_candidate_is_listed_several_times',
      () {
        // Arrange
        final random = ScriptedRandomSource([0, 1, 2, 3]);
        final source = RandomPieceSource(const [
          Pebble(2),
          Pebble(2),
          Pebble(2),
          Pebble(4),
        ], random);

        // Act
        final weights = [
          for (var i = 0; i < 4; i++)
            switch (source.next()) {
              Present(:final value) => value.weight,
              Empty() => fail('a random source never runs out'),
            },
        ];

        // Assert
        expect(weights, [2, 2, 2, 4]);
      },
    );

    test('should_never_be_exhausted_when_pieces_are_taken', () {
      // Arrange
      final source = RandomPieceSource(
        candidates,
        ScriptedRandomSource(List.filled(20, 0)),
      );

      // Act
      final taken = [for (var i = 0; i < 20; i++) source.next().isPresent];
      final exhausted = source.isExhausted();

      // Assert
      expect(taken, everyElement(isTrue));
      expect(exhausted, isFalse);
    });

    test('should_throw_argument_error_when_there_are_no_candidates', () {
      // Arrange
      RandomPieceSource<Pebble> build() =>
          RandomPieceSource(const [], ScriptedRandomSource(const []));

      // Act
      final act = build;

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_ignore_later_changes_when_the_candidate_list_is_modified', () {
      // Arrange
      final list = [const Pebble(10)];
      final random = ScriptedRandomSource([0]);
      final source = RandomPieceSource(list, random);

      // Act
      list.add(const Pebble(20));
      final drawn = source.next();

      // Assert
      expect(drawn, const Optional.of(Pebble(10)));
      expect(random.requestedMaximums, [1]);
    });
  });
}
