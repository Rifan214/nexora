import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';
import '../models/download_history_item.dart';
import '../models/media_download_type.dart';
import '../models/media_metadata.dart';
import '../providers/history_provider.dart';
import '../repositories/media_repository.dart';
import '../services/device_file_service.dart';
import '../utils/platform_display.dart';
import 'download_progress_status.dart';
import 'media_card_parts.dart';
import 'nexora_button.dart';
import 'nexora_floating_notification.dart';
import 'nexora_state_panel.dart';
import 'platform_brand_icon.dart';

class HistoryContent extends ConsumerStatefulWidget {
  const HistoryContent({super.key});

  @override
  ConsumerState<HistoryContent> createState() => _HistoryContentState();
}

class _HistoryContentState extends ConsumerState<HistoryContent> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<DownloadHistoryItem> _sourceDownloads = const [];
  List<DownloadHistoryItem> _visibleDownloads = const [];
  var _searchQuery = '';
  var _mediaFilter = _HistoryMediaFilter.all;
  String? _platformFilter;
  var _sortOrder = _HistorySortOrder.newestFirst;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(downloadHistoryProvider);
    final historyController = ref.read(downloadHistoryProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final loadedDownloads = historyState.valueOrNull;
    if (loadedDownloads != null) {
      _replaceSourceDownloads(loadedDownloads);
    }
    final availablePlatforms = _extractAvailablePlatforms(_sourceDownloads);
    final header = _HistoryHeader(
      textTheme: textTheme,
      searchController: _searchController,
      searchQuery: _searchQuery,
      selectedFilter: _mediaFilter,
      availablePlatforms: availablePlatforms,
      selectedPlatform: _platformFilter,
      selectedSortOrder: _sortOrder,
      onSearchChanged: _onSearchChanged,
      onClearSearch: _clearSearch,
      onFilterSelected: _setMediaFilter,
      onPlatformSelected: _setPlatformFilter,
      onSortSelected: _setSortOrder,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
        child: historyState.when(
          data: (downloads) {
            _replaceSourceDownloads(downloads);
            return _HistoryList(
              header: header,
              sourceIsEmpty: downloads.isEmpty,
              visibleDownloads: _visibleDownloads,
              onOpen: (download) {
                unawaited(_openHistoryFile(ref, download.localFilePath));
              },
              onDelete: (download) {
                unawaited(
                  _confirmAndDeleteHistoryItem(
                    context,
                    ref,
                    historyController,
                    download,
                  ),
                );
              },
            );
          },
          loading: () => _HistoryStateList(
            header: header,
            panel: const NexoraStatePanel(
              title: 'Loading history',
              message: 'Loading completed downloads from this device.',
              isLoading: true,
            ),
          ),
          error: (_, __) => _HistoryStateList(
            header: header,
            panel: const NexoraStatePanel(
              title: 'History unavailable',
              message: 'Unable to load saved download history.',
              tone: NexoraStateTone.error,
            ),
          ),
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    if (_searchQuery.isNotEmpty) {
      setState(() {
        _searchQuery = '';
        _rebuildVisibleDownloads();
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted || _searchQuery == value) {
        return;
      }
      setState(() {
        _searchQuery = value;
        _rebuildVisibleDownloads();
      });
    });
  }

  void _setMediaFilter(_HistoryMediaFilter filter) {
    if (filter == _mediaFilter) {
      return;
    }
    setState(() {
      _mediaFilter = filter;
      _rebuildVisibleDownloads();
    });
  }

  void _setPlatformFilter(String? platform) {
    if (platform == _platformFilter) {
      return;
    }
    setState(() {
      _platformFilter = platform;
      _rebuildVisibleDownloads();
    });
  }

  List<String> _extractAvailablePlatforms(List<DownloadHistoryItem> downloads) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in downloads) {
      final raw = item.platform?.trim().toLowerCase();
      if (raw != null && raw.isNotEmpty && seen.add(raw)) {
        result.add(raw);
      }
    }
    return result;
  }

  void _setSortOrder(_HistorySortOrder sortOrder) {
    if (sortOrder == _sortOrder) {
      return;
    }
    setState(() {
      _sortOrder = sortOrder;
      _rebuildVisibleDownloads();
    });
  }

  void _replaceSourceDownloads(List<DownloadHistoryItem> downloads) {
    if (identical(_sourceDownloads, downloads)) {
      return;
    }
    _sourceDownloads = downloads;
    if (_platformFilter != null &&
        !downloads.any(
          (item) => item.platform?.trim().toLowerCase() == _platformFilter,
        )) {
      _platformFilter = null;
    }
    _rebuildVisibleDownloads();
  }

  void _rebuildVisibleDownloads() {
    _visibleDownloads = _HistoryViewPipeline(
      query: _searchQuery,
      mediaFilter: _mediaFilter,
      platformFilter: _platformFilter,
      sortOrder: _sortOrder,
    ).apply(_sourceDownloads);
  }

  Future<void> _confirmAndDeleteHistoryItem(
    BuildContext context,
    WidgetRef ref,
    DownloadHistoryController historyController,
    DownloadHistoryItem download,
  ) async {
    final deleteOption = await showDialog<_HistoryDeleteOption>(
      context: context,
      builder: (context) => const _HistoryDeleteDialog(),
    );

    if (deleteOption == null) {
      return;
    }

    await historyController.deleteHistoryItem(download.id);

    final updatedHistory = ref.read(downloadHistoryProvider).valueOrNull;
    if (updatedHistory == null ||
        updatedHistory.any((item) => item.id == download.id)) {
      return;
    }

    if (deleteOption == _HistoryDeleteOption.historyAndFile) {
      await ref
          .read(deviceFileServiceProvider)
          .deleteFileIfPresent(download.localFilePath);
    }

    if (!context.mounted) {
      return;
    }

    final message = deleteOption == _HistoryDeleteOption.historyAndFile
        ? 'Download removed'
        : 'History removed';
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(buildNexoraFloatingNotification(context, title: message));
  }

  Future<void> _openHistoryFile(WidgetRef ref, String path) async {
    try {
      await ref.read(mediaRepositoryProvider).openDownloadedFile(path);
    } catch (_) {
      // The card only enables tapping after confirming that the file exists.
    }
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({
    required this.textTheme,
    required this.searchController,
    required this.searchQuery,
    required this.selectedFilter,
    required this.availablePlatforms,
    required this.selectedPlatform,
    required this.selectedSortOrder,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onFilterSelected,
    required this.onPlatformSelected,
    required this.onSortSelected,
  });

  final TextTheme textTheme;
  final TextEditingController searchController;
  final String searchQuery;
  final _HistoryMediaFilter selectedFilter;
  final List<String> availablePlatforms;
  final String? selectedPlatform;
  final _HistorySortOrder selectedSortOrder;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<_HistoryMediaFilter> onFilterSelected;
  final ValueChanged<String?> onPlatformSelected;
  final ValueChanged<_HistorySortOrder> onSortSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = NexoraSemanticColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Text(
          'History',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Saved downloads and platform filters.',
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: AppSizes.buttonMd,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            style: textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Search downloads...',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 10,
              ),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadii.input,
                borderSide: BorderSide(color: semantic.hairlineBorder, width: 1),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _HistoryFilterBar(
          selectedFilter: selectedFilter,
          availablePlatforms: availablePlatforms,
          selectedPlatform: selectedPlatform,
          selectedSortOrder: selectedSortOrder,
          onSelected: onFilterSelected,
          onPlatformSelected: onPlatformSelected,
          onSortSelected: onSortSelected,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _HistoryStateList extends StatelessWidget {
  const _HistoryStateList({required this.header, required this.panel});

  final Widget header;
  final Widget panel;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: AppSpacing.pageHorizontal,
      itemCount: 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return header;
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          child: panel,
        );
      },
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.header,
    required this.sourceIsEmpty,
    required this.visibleDownloads,
    required this.onOpen,
    required this.onDelete,
  });

  final Widget header;
  final bool sourceIsEmpty;
  final List<DownloadHistoryItem> visibleDownloads;
  final ValueChanged<DownloadHistoryItem> onOpen;
  final ValueChanged<DownloadHistoryItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final showsStatePanel = sourceIsEmpty || visibleDownloads.isEmpty;
    final itemCount = showsStatePanel ? 2 : visibleDownloads.length + 1;

    return ListView.builder(
      padding: AppSpacing.pageHorizontal,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == 0) {
          return header;
        }
        if (sourceIsEmpty) {
          return const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.xxl),
            child: NexoraStatePanel(
              title: 'No completed downloads',
              message:
                  'Completed downloads saved on this device will appear here.',
              icon: Icons.history_rounded,
            ),
          );
        }
        if (visibleDownloads.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.xxl),
            child: NexoraStatePanel(
              title: 'No matching downloads found.',
              message: 'Try a different search or filter.',
              icon: Icons.search_off_rounded,
            ),
          );
        }

        final download = visibleDownloads[index - 1];
        final isLastDownload = index == visibleDownloads.length;
        return Padding(
          padding: EdgeInsets.only(
            bottom: isLastDownload
                ? AppSpacing.xl + AppSpacing.xxl
                : AppSpacing.xl,
          ),
          child: _HistoryDownloadCard(
            download: download,
            onOpen: () => onOpen(download),
            onDelete: () => onDelete(download),
          ),
        );
      },
    );
  }
}

enum _HistoryMediaFilter { all, videos, audio }

enum _HistorySortOrder { newestFirst, oldestFirst }

class _HistoryViewPipeline {
  const _HistoryViewPipeline({
    required this.query,
    required this.mediaFilter,
    required this.sortOrder,
    this.platformFilter,
  });

  final String query;
  final _HistoryMediaFilter mediaFilter;
  final _HistorySortOrder sortOrder;
  final String? platformFilter;

  List<DownloadHistoryItem> apply(List<DownloadHistoryItem> downloads) {
    final normalizedQuery = query.trim().toLowerCase();
    final searched = normalizedQuery.isEmpty
        ? downloads
        : [
            for (final download in downloads)
              if (_matchesSearch(download, normalizedQuery)) download,
          ];
    final filtered = [
      for (final download in searched)
        if (_matchesMediaFilter(download) && _matchesPlatformFilter(download))
          download,
    ];
    final sorted = List<DownloadHistoryItem>.of(filtered);
    sorted.sort(_compareByCreatedAt);
    return sorted;
  }

  bool _matchesPlatformFilter(DownloadHistoryItem download) {
    if (platformFilter == null) {
      return true;
    }
    return download.platform?.trim().toLowerCase() == platformFilter;
  }

  bool _matchesMediaFilter(DownloadHistoryItem download) {
    return switch (mediaFilter) {
      _HistoryMediaFilter.all => true,
      _HistoryMediaFilter.videos => download.mediaType == MediaDownloadType.video,
      _HistoryMediaFilter.audio => download.mediaType == MediaDownloadType.audio,
    };
  }

  bool _matchesSearch(DownloadHistoryItem download, String query) {
    if (download.title.toLowerCase().contains(query)) {
      return true;
    }
    final uploader = download.uploader?.toLowerCase();
    if (uploader != null && uploader.contains(query)) {
      return true;
    }
    final platform = download.platform?.toLowerCase();
    if (platform != null &&
        (platform.contains(query) ||
            formatPlatformDisplayName(platform)
                .toLowerCase()
                .contains(query))) {
      return true;
    }
    return false;
  }

  int _compareByCreatedAt(DownloadHistoryItem left, DownloadHistoryItem right) {
    final comparison = left.createdAt.compareTo(right.createdAt);
    return sortOrder == _HistorySortOrder.newestFirst
        ? -comparison
        : comparison;
  }
}

class _HistoryFilterBar extends StatelessWidget {
  const _HistoryFilterBar({
    required this.selectedFilter,
    required this.availablePlatforms,
    required this.selectedPlatform,
    required this.selectedSortOrder,
    required this.onSelected,
    required this.onPlatformSelected,
    required this.onSortSelected,
  });

  final _HistoryMediaFilter selectedFilter;
  final List<String> availablePlatforms;
  final String? selectedPlatform;
  final _HistorySortOrder selectedSortOrder;
  final ValueChanged<_HistoryMediaFilter> onSelected;
  final ValueChanged<String?> onPlatformSelected;
  final ValueChanged<_HistorySortOrder> onSortSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = NexoraSemanticColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _HistoryMediaFilter.values.length; i++) ...[
                      _FilterPill(
                        label: _historyFilterLabel(_HistoryMediaFilter.values[i]),
                        selected: selectedFilter == _HistoryMediaFilter.values[i],
                        onTap: () => onSelected(_HistoryMediaFilter.values[i]),
                      ),
                      if (i != _HistoryMediaFilter.values.length - 1)
                        const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Container(
              height: 34,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: semantic.hairlineBorder, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SortSegment(
                    label: 'Newest',
                    selected: selectedSortOrder == _HistorySortOrder.newestFirst,
                    onTap: () => onSortSelected(_HistorySortOrder.newestFirst),
                  ),
                  _SortSegment(
                    label: 'Oldest',
                    selected: selectedSortOrder == _HistorySortOrder.oldestFirst,
                    onTap: () => onSortSelected(_HistorySortOrder.oldestFirst),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (availablePlatforms.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'All Platforms',
                  selected: selectedPlatform == null,
                  onTap: () => onPlatformSelected(null),
                ),
                for (final platform in availablePlatforms) ...[
                  const SizedBox(width: 6),
                  _FilterPill(
                    label: formatPlatformDisplayName(platform),
                    platformIconId: platform,
                    selected: selectedPlatform == platform,
                    onTap: () => onPlatformSelected(
                      selectedPlatform == platform ? null : platform,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.platformIconId,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? platformIconId;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = NexoraSemanticColors.of(context);
    final foreground =
        selected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primary
                : colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? colorScheme.primary : semantic.hairlineBorder,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (platformIconId != null) ...[
                PlatformBrandIcon(
                  platform: platformIconId!,
                  size: 13,
                  color: foreground,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortSegment extends StatelessWidget {
  const _SortSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Sort $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colorScheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: selected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

String _historyFilterLabel(_HistoryMediaFilter filter) {
  return switch (filter) {
    _HistoryMediaFilter.all => 'All',
    _HistoryMediaFilter.videos => 'Videos',
    _HistoryMediaFilter.audio => 'Audio',
  };
}

enum _HistoryDeleteOption { historyOnly, historyAndFile }

class _HistoryDeleteDialog extends StatefulWidget {
  const _HistoryDeleteDialog();

  @override
  State<_HistoryDeleteDialog> createState() => _HistoryDeleteDialogState();
}

class _HistoryDeleteDialogState extends State<_HistoryDeleteDialog> {
  _HistoryDeleteOption _selectedOption = _HistoryDeleteOption.historyOnly;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
      title: const Text('Delete this download?'),
      content: RadioGroup<_HistoryDeleteOption>(
        groupValue: _selectedOption,
        onChanged: (option) {
          if (option != null) {
            setState(() => _selectedOption = option);
          }
        },
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Choose what to remove.'),
            SizedBox(height: AppSpacing.sm),
            RadioListTile<_HistoryDeleteOption>(
              contentPadding: EdgeInsets.zero,
              value: _HistoryDeleteOption.historyOnly,
              title: Text('History only'),
              subtitle: Text('Keep the downloaded file on this device.'),
            ),
            RadioListTile<_HistoryDeleteOption>(
              contentPadding: EdgeInsets.zero,
              value: _HistoryDeleteOption.historyAndFile,
              title: Text('History and downloaded file'),
              subtitle: Text('Remove the saved file from this device.'),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: NexoraDialogButtonStyles.secondary(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selectedOption),
          style: NexoraDialogButtonStyles.destructive(context),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}

class _HistoryDownloadCard extends ConsumerStatefulWidget {
  const _HistoryDownloadCard({
    required this.download,
    required this.onOpen,
    required this.onDelete,
  });

  final DownloadHistoryItem download;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  ConsumerState<_HistoryDownloadCard> createState() => _HistoryDownloadCardState();
}

class _HistoryDownloadCardState extends ConsumerState<_HistoryDownloadCard> {
  late Future<bool> _fileExists;

  @override
  void initState() {
    super.initState();
    _fileExists = _checkFileExists();
  }

  @override
  void didUpdateWidget(covariant _HistoryDownloadCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.download.localFilePath != widget.download.localFilePath) {
      _fileExists = _checkFileExists();
    }
  }

  Future<bool> _checkFileExists() async {
    return ref
        .read(deviceFileServiceProvider)
        .fileExists(widget.download.localFilePath);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _fileExists,
      builder: (context, snapshot) {
        final isFileMissing =
            snapshot.connectionState == ConnectionState.done &&
            snapshot.data != true;
        final isFileAvailable =
            snapshot.connectionState == ConnectionState.done &&
            snapshot.data == true;
        return _buildCard(
          context,
          isFileMissing: isFileMissing,
          isFileAvailable: isFileAvailable,
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required bool isFileMissing,
    required bool isFileAvailable,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final mediaTypeLabel = _mediaTypeLabel(widget.download);
    final qualityLabel = widget.download.selectedQuality;

    return Card(
      child: InkWell(
        onTap: isFileAvailable ? widget.onOpen : null,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: AppSizes.compactCoverWidth,
                    height: AppSizes.compactCoverHeight,
                    child: NexoraMediaThumbnail(
                      metadata: _thumbnailMetadata(widget.download),
                      mediaType: widget.download.mediaType,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.download.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          [
                            if (widget.download.platform != null)
                              formatPlatformDisplayName(
                                widget.download.platform!,
                              ),
                            if (qualityLabel != null &&
                                qualityLabel != mediaTypeLabel)
                              qualityLabel,
                            mediaTypeLabel,
                            if (formatByteCount(
                                    widget.download.fileSizeBytes) !=
                                null)
                              formatByteCount(widget.download.fileSizeBytes)!,
                          ].join(' \u2022 '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove from history',
                    color: Theme.of(context).colorScheme.error,
                    onPressed: widget.onDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
              if (isFileMissing) ...[
                const SizedBox(height: AppSpacing.xs),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: MediaBadge(
                    label: 'File Missing',
                    tone: MediaBadgeTone.error,
                    icon: Icons.error_outline_rounded,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  MediaMetadata _thumbnailMetadata(DownloadHistoryItem item) {
    return MediaMetadata(
      platform: 'local',
      title: item.title,
      thumbnailUrl: item.thumbnailUrl,
      durationSeconds: item.durationSeconds,
      webpageUrl: '',
      extractor: 'local',
      extractorKey: 'Local',
    );
  }

  String _mediaTypeLabel(DownloadHistoryItem item) {
    return item.mediaType == MediaDownloadType.audio ? 'MP3' : 'Video';
  }
}
