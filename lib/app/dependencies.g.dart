// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dependencies.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Bound once at the composition root. Presentation sees only the domain port.

@ProviderFor(noticeRepository)
final noticeRepositoryProvider = NoticeRepositoryProvider._();

/// Bound once at the composition root. Presentation sees only the domain port.

final class NoticeRepositoryProvider
    extends
        $FunctionalProvider<
          NoticeRepository,
          NoticeRepository,
          NoticeRepository
        >
    with $Provider<NoticeRepository> {
  /// Bound once at the composition root. Presentation sees only the domain port.
  NoticeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noticeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noticeRepositoryHash();

  @$internal
  @override
  $ProviderElement<NoticeRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NoticeRepository create(Ref ref) {
    return noticeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NoticeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NoticeRepository>(value),
    );
  }
}

String _$noticeRepositoryHash() => r'1d999a71b0c5fb9f43e09484f162e801758251a2';

@ProviderFor(debugOptions)
final debugOptionsProvider = DebugOptionsProvider._();

final class DebugOptionsProvider
    extends $FunctionalProvider<DebugOptions, DebugOptions, DebugOptions>
    with $Provider<DebugOptions> {
  DebugOptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'debugOptionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$debugOptionsHash();

  @$internal
  @override
  $ProviderElement<DebugOptions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DebugOptions create(Ref ref) {
    return debugOptions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DebugOptions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DebugOptions>(value),
    );
  }
}

String _$debugOptionsHash() => r'af8e3df28cd27876326d9e84e70b0e88d431b70b';
