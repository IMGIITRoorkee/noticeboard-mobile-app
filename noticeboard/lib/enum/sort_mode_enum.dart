// Search result order; `param` is the backend's `sort` value.
enum SortMode {
  relevance('relevance', 'Most relevant'),
  date('date', 'Most recent');

  const SortMode(this.param, this.label);
  final String param;
  final String label;
}
