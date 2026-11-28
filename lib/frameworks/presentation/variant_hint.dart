import '../l10n/generated/app_localizations.dart';

/// Translated hint of one variant. Registered per variant id in the
/// composition root, so a new variant adds an entry instead of editing the
/// screens (no conditional on the variant in them).
typedef VariantHint = String Function(AppLocalizations l10n);
