import 'key_value_store.dart';

/// A [IKeyValueStore] that keeps its texts encrypted, for what nobody else
/// may read: the tokens of the account.
///
/// It adds no method. It is a different type so that a store that does not
/// encrypt cannot be used here by mistake: the compiler rejects it.
abstract interface class ISecureKeyValueStore implements IKeyValueStore {}
