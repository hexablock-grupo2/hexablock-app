/// The colours of the game's tiles, shared by the variants that use colour
/// (Hexa Lines paints cells, Hexa Sort stacks coloured chips).
///
/// The project's own enum, not a Flutter colour: the domain imports no
/// framework. The screen decides which real colour each one shows.
enum TileColor { red, orange, yellow, green, blue, purple }
