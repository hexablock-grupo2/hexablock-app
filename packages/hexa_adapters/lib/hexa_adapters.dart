/// Layer 3 (Interface Adapters) of HexaBlock Suite: the aspects that wrap
/// the generic use cases, the adapters that implement the ports of layer 2,
/// and the presentation contracts that the screens of layer 4 code against.
///
/// It depends only on the inner layers and on the libraries it adapts. It
/// never imports a screen, a widget or anything in the app's `lib/`.
library;

export 'src/audio/audio_event_listener.dart';
export 'src/audio/audio_facade.dart';
export 'src/audio/sound_player.dart';
export 'src/catalog/playable_variant.dart';
export 'src/catalog/playable_variant_contract.dart';
export 'src/catalog/variant_catalog.dart';
export 'src/catalog/variant_descriptor.dart';
export 'src/catalog/variant_module.dart';
export 'src/decorators/active_game_log_formatter.dart';
export 'src/decorators/error_handling_decorator.dart';
export 'src/decorators/logging_decorator.dart';
export 'src/dtos/level_dto.dart';
export 'src/dtos/level_dto_json.dart';
export 'src/dtos/level_progress_dto.dart';
export 'src/dtos/progress_dto.dart';
export 'src/dtos/result_submission_dto.dart';
export 'src/dtos/saved_game_dto.dart';
export 'src/http/api_request.dart';
export 'src/http/api_response.dart';
export 'src/http/auth_token_source.dart';
export 'src/http/hexa_api_client.dart';
export 'src/http/leaderboard_submission.dart';
export 'src/levels/asset_level_source.dart';
export 'src/levels/asset_reader.dart';
export 'src/levels/composite_level_source.dart';
export 'src/levels/endless_game_factory_provider.dart';
export 'src/levels/fit_level_reader.dart';
export 'src/levels/level_game_factory_provider.dart';
export 'src/levels/level_reader.dart';
export 'src/levels/level_repository.dart';
export 'src/levels/level_source.dart';
export 'src/levels/sort_level_reader.dart';
export 'src/presentation/game/game_use_cases.dart';
export 'src/presentation/game/game_view_model.dart';
export 'src/presentation/game/game_view_model_contract.dart';
export 'src/presentation/mappers/board_view_mapper.dart';
export 'src/presentation/mappers/cell_view_mapper.dart';
export 'src/presentation/mappers/game_panel_mapper.dart';
export 'src/presentation/mappers/gesture_to_move_mapper.dart';
export 'src/presentation/observable_view_model.dart';
export 'src/presentation/presentation_errors.dart';
export 'src/presentation/views/board_gesture.dart';
export 'src/presentation/views/board_view.dart';
export 'src/presentation/views/cell_view.dart';
export 'src/presentation/views/forms.dart';
export 'src/presentation/views/game_message_view.dart';
export 'src/presentation/views/game_screen_state.dart';
export 'src/presentation/views/panel_view.dart';
export 'src/repositories/listening_game_session_repository.dart';
export 'src/repositories/local_game_session_repository.dart';
export 'src/repositories/local_progress_repository.dart';
export 'src/repositories/local_settings_repository.dart';
export 'src/repositories/secure_auth_token_repository.dart';
export 'src/serializers/board_serializer.dart';
export 'src/serializers/fit_state_serializer.dart';
export 'src/serializers/lines_state_serializer.dart';
export 'src/serializers/merge_state_serializer.dart';
export 'src/serializers/sort_state_serializer.dart';
export 'src/serializers/state_serializer.dart';
export 'src/shared/adapter_errors.dart';
export 'src/shared/json_map.dart';
export 'src/storage/key_value_store.dart';
export 'src/storage/secure_key_value_store.dart';
export 'src/variants/fit/hexa_fit_module.dart';
export 'src/variants/lines/hexa_lines_module.dart';
export 'src/variants/merge/hexa_merge_module.dart';
export 'src/variants/sort/hexa_sort_module.dart';
