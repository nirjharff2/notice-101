import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/notices/domain/debug_options.dart';
import '../features/notices/domain/notice_repository.dart';

part 'dependencies.g.dart';

/// Bound once at the composition root. Presentation sees only the domain port.
@Riverpod(keepAlive: true)
NoticeRepository noticeRepository(Ref ref) =>
    throw StateError('Override noticeRepositoryProvider at the app boundary.');

@Riverpod(keepAlive: true)
DebugOptions debugOptions(Ref ref) => DebugOptions();
