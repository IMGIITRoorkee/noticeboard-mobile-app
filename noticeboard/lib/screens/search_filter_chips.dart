import 'package:flutter/material.dart' hide Banner;
import '../models/filters_list.dart';
import '../styles/list_notices_consts.dart';

// Gmail-style pill: outlined when idle, filled with a clear button when set.
class SearchChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final bool toggle; // on/off chip, no dropdown
  final bool enabled;
  SearchChip(
      {required this.label,
      required this.active,
      required this.onTap,
      this.onClear,
      this.toggle = false,
      this.enabled = true});

  @override
  Widget build(BuildContext context) {
    Color fg = !enabled
        ? Color(0xFFB0B0B0)
        : (active ? globalBlueColor : Color(0xFF444444));
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Material(
        color: active ? globalLightBlueColor : Colors.white,
        shape: StadiumBorder(
            side: BorderSide(
                color: !enabled
                    ? Color(0xFFE3E3E3)
                    : (active ? globalBlueColor : Color(0xFFC4C7C5)))),
        child: InkWell(
          customBorder: StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 34.0,
            padding: EdgeInsets.only(left: toggle ? 10.0 : 14.0, right: toggle ? 14.0 : 6.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (toggle)
                  Padding(
                    padding: const EdgeInsets.only(right: 4.0),
                    child: Icon(active ? Icons.check : Icons.add,
                        size: 16.0, color: fg),
                  ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 160.0),
                  child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13.0,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w500,
                          color: fg)),
                ),
                if (!toggle)
                  active && onClear != null
                    ? InkWell(
                        onTap: onClear,
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Icon(Icons.close, size: 16.0, color: fg),
                        ))
                    : Icon(Icons.arrow_drop_down, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DateChoice {
  final String label;
  final int? days; // null = custom range
  const DateChoice(this.label, this.days);
}

const List<DateChoice> dateChoices = [
  DateChoice('Past week', 7),
  DateChoice('Past month', 30),
  DateChoice('Past 6 months', 182),
  DateChoice('Past year', 365),
  DateChoice('Custom range', null),
];

Widget _sheetHandle() => Center(
      child: Container(
        margin: EdgeInsets.only(top: 10.0, bottom: 6.0),
        width: 36.0,
        height: 4.0,
        decoration: BoxDecoration(
            color: Color(0xFFD0D0D0), borderRadius: BorderRadius.circular(2)),
      ),
    );

Future<DateChoice?> showDateSheet(BuildContext context, String? current) {
  return showModalBottomSheet<DateChoice>(
    context: context,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0))),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetHandle(),
          Padding(
            padding: EdgeInsets.fromLTRB(20.0, 6.0, 20.0, 6.0),
            child: Text('Date',
                style: TextStyle(fontSize: 16.0, fontWeight: FontWeight.w700)),
          ),
          ...dateChoices.map((c) => ListTile(
                title: Text(c.label),
                trailing: c.label == current
                    ? Icon(Icons.check, color: globalBlueColor)
                    : (c.days == null ? Icon(Icons.date_range) : null),
                onTap: () => Navigator.pop(context, c),
              )),
          SizedBox(height: 8.0),
        ],
      ),
    ),
  );
}

// Either a banner/group, or one of the special lists (Important, Expired).
class CategoryPick {
  final GlobalSelection? banner;
  final String? special;
  CategoryPick({this.banner, this.special});
}

Future<CategoryPick?> showCategorySheet(BuildContext context,
    List<Category> categories, GlobalSelection? selected,
    {List<String> specials = const [],
    String? special,
    Map<String, String> blockedSpecials = const {}}) {
  return showModalBottomSheet<CategoryPick>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0))),
    builder: (context) => _CategorySheet(
        categories: categories,
        selected: selected,
        specials: specials,
        special: special,
        blockedSpecials: blockedSpecials),
  );
}

class _CategorySheet extends StatefulWidget {
  final List<Category> categories;
  final GlobalSelection? selected;
  final List<String> specials;
  final String? special;
  // Special -> the filter it can't be mixed with, e.g. {'Expired': 'Date'}
  final Map<String, String> blockedSpecials;
  _CategorySheet(
      {required this.categories,
      this.selected,
      this.specials = const [],
      this.special,
      this.blockedSpecials = const {}});
  @override
  _CategorySheetState createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  Category? _group;
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Reopen on the group that holds the current pick.
    String? slug = widget.selected?.globalSlug;
    if (slug != null) {
      for (Category c in widget.categories) {
        if (c.mainSlug == slug || c.bannerList!.any((b) => b.slug == slug)) {
          _group = c;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sheetHandle(),
            Row(
              children: [
                _group == null
                    ? SizedBox(width: 20.0)
                    : IconButton(
                        icon: Icon(Icons.arrow_back),
                        onPressed: () => setState(() {
                              _group = null;
                              _query = '';
                            })),
                Text(_group?.mainDisplay ?? 'Category',
                    style:
                        TextStyle(fontSize: 16.0, fontWeight: FontWeight.w700)),
              ],
            ),
            Expanded(child: _group == null ? _groups() : _banners(_group!)),
          ],
        ),
      ),
    );
  }

  Widget _groups() {
    return ListView(
      children: [
        ...widget.categories
            .where((c) => c.bannerList!.isNotEmpty)
            .map((c) => ListTile(
                  title: Text(c.mainDisplay!),
                  subtitle: Text('${c.bannerList!.length} options'),
                  trailing: Icon(Icons.chevron_right),
                  onTap: () => setState(() => _group = c),
                )),
        // Rarely used, so last (as on the web)
        for (String name in widget.specials) ...[
          Divider(height: 1.0),
          ListTile(
            enabled: !widget.blockedSpecials.containsKey(name),
            title: Text(name),
            subtitle: widget.blockedSpecials.containsKey(name)
                ? Text(
                    "Can't be combined with ${widget.blockedSpecials[name]} yet")
                : null,
            trailing: name == widget.special
                ? Icon(Icons.check, color: globalBlueColor)
                : null,
            onTap: () => Navigator.pop(context, CategoryPick(special: name)),
          ),
        ],
      ],
    );
  }

  Widget _banners(Category group) {
    String q = _query.toLowerCase();
    List<Banner> items = group.bannerList!
        .where((b) => b.display!.toLowerCase().contains(q))
        .toList();
    String? current = widget.selected?.globalSlug;
    Widget tile(String text, String slug, bool bold) => ListTile(
          dense: true,
          title: Text(text,
              style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.normal)),
          trailing: slug == current
              ? Icon(Icons.check, color: globalBlueColor)
              : null,
          onTap: () => Navigator.pop(
              context,
              CategoryPick(
                  banner: GlobalSelection(
                      globalDisplayName: group.mainDisplay,
                      globalSlug: slug,
                      display: text))),
        );
    return Column(
      children: [
        if (group.bannerList!.length > 8)
          Padding(
            padding: EdgeInsets.fromLTRB(16.0, 0, 16.0, 6.0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: Icon(Icons.search, color: globalBlueColor),
                hintText: 'Search ${group.mainDisplay!.toLowerCase()}',
                filled: true,
                fillColor: globalLightBlueColor,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24.0),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
        Expanded(
          child: ListView(
            children: [
              if (q.isEmpty)
                tile('All ' + group.mainDisplay!, group.mainSlug!, true),
              ...items.map((b) => tile(b.display!, b.slug!, false)),
            ],
          ),
        ),
      ],
    );
  }
}
