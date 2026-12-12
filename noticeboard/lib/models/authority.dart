/// A node of the noticeboard category tree: the root, a group such as
/// Bhawans, or an authority that posts notices.
class Authority {
  final String slug;
  final String name;
  final bool subscribed;
  final List<Authority> children;

  Authority({
    required this.slug,
    required this.name,
    this.subscribed = false,
    this.children = const [],
  });

  factory Authority.fromJSON(dynamic json) {
    final List children = json['subcategories'] ?? [];
    return Authority(
      slug: json['slug'],
      name: json['name'],
      subscribed: json['subscribed'] ?? false,
      children: children.map((child) => Authority.fromJSON(child)).toList(),
    );
  }

  /// The authorities below this node, or the node itself if it has none.
  /// Only these can be switched; a group is on when all of its leaves are.
  Iterable<Authority> get leaves => children.isEmpty
      ? [this]
      : children.expand((child) => child.leaves);

  Iterable<Authority> get nodes =>
      [this].followedBy(children.expand((child) => child.nodes));
}
