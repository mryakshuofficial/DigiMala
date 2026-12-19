class PageRequest {
  const PageRequest({this.cursor, this.limit = 25});

  final String? cursor;
  final int limit;

  Map<String, Object?> toQuery() => {
    if (cursor != null) 'cursor': cursor,
    'limit': limit.clamp(1, 100),
  };
}

class Page<T> {
  const Page({
    required this.items,
    this.nextCursor,
    this.totalCount,
    this.hasMore = false,
  });

  final List<T> items;
  final String? nextCursor;
  final int? totalCount;
  final bool hasMore;
}
