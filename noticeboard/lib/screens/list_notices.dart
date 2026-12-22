import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:focused_menu/modals.dart';
import 'package:noticeboard/bloc/notice_detail_bloc.dart';
import 'package:noticeboard/enum/current_widget_enum.dart';
import 'package:noticeboard/models/filters_list.dart';
import 'package:noticeboard/models/notice_intro.dart';
import 'package:noticeboard/models/paginated_info.dart';
import 'package:noticeboard/services/auth/auth_repository.dart';
import '../enum/list_notices_enum.dart';
import '../enum/sort_mode_enum.dart';
import '../bloc/list_notices_bloc.dart';
import '../global/global_constants.dart';
import '../global/global_functions.dart';
import 'package:focused_menu/focused_menu.dart';
import 'filters.dart';
import 'search_filter_chips.dart';
import '../repository/filters_repository.dart';
import 'package:date_format/date_format.dart';
import '../styles/list_notices_consts.dart';

class ListNotices extends StatefulWidget {
  final ListNoticeMetaData? listNoticeMetaData;
  ListNotices({required this.listNoticeMetaData});
  @override
  _ListNoticesState createState() => _ListNoticesState();
}

class _ListNoticesState extends State<ListNotices> {
  final ListNoticesBloc _listNoticesBloc = ListNoticesBloc(); // search
  final AuthRepository _authRepository = AuthRepository();
  final NoticeDetailBloc _noticeDetailBloc = NoticeDetailBloc();
  TextEditingController? _controller;
  bool _hasQuery = false; // sort buttons show only with a query

  @override
  void initState() {
    _controller = TextEditingController(); // search
    _listNoticesBloc.context = context;
    _listNoticesBloc.listNoticeMetaData = widget.listNoticeMetaData;
    _controller!.addListener(_handleQueryChanges);
    _listNoticesBloc.dynamicFetch = widget.listNoticeMetaData!.dynamicFetch;
    _listNoticesBloc.dynamicFetchNotices();
    _noticeDetailBloc.eventStream.asBroadcastStream().listen((currentWidget) {
      if (currentWidget == CurrentWidget.listNotices) {
        _listNoticesBloc.dynamicFetchNotices();
      }
    });
    super.initState();
  }

  Future<void> refreshNotices() async {
    _listNoticesBloc.refreshNotices();
    await Future.delayed(Duration(seconds: 1));
  }

  _handleQueryChanges() {
    _listNoticesBloc.querySink.add(_controller!.text);
    bool hasQuery = _controller!.text.trim().isNotEmpty;
    if (hasQuery != _hasQuery) setState(() => _hasQuery = hasQuery);
  }

  void clearSearch() {
    _controller!.clear();
    _listNoticesBloc.resetSortMode();
    if (_category != null || _dates != null || _only != null) {
      setState(() {
        _category = null;
        _dates = null;
        _dateLabel = null;
        _only = null;
      });
      _listNoticesBloc.setSearchFilter(null, refetch: false);
    }
  }

  // Search chips: same endpoints the filter panel builds.
  GlobalSelection? _category;
  DateTimeRange? _dates;
  String? _dateLabel;
  List<Category>? _categories;
  // Backend can't mix these with Category/Date or each other, so one at a time.
  // Important and Expired live in the Category sheet; Bookmarked is its own chip.
  static const List<String> _inCategory = ['Important', 'Expired'];
  static const Map<String, String> _onlyEndpoints = {
    'Important': 'api/noticeboard/new/?important=true',
    'Expired': 'api/noticeboard/old/?expired=true',
    'Bookmarked': 'api/noticeboard/star_filter_view/?starred=true',
  };
  String? _only;
  bool get _expired => _only == 'Expired';

  bool get _rangeOrCategory => _category != null || _dates != null;

  void _blocked(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _toggleOnly(String name) {
    if (_only != null && _only != name)
      return _blocked('Turn off $_only to use $name');
    if (_rangeOrCategory)
      return _blocked('$name can\'t be combined with Category or Date yet');
    setState(() => _only = _only == name ? null : name);
    _applyChipFilters();
  }

  void _applyChipFilters() {
    String? range;
    if (_dates != null) {
      String s = formatDate(_dates!.start, [yyyy, '-', mm, '-', dd]);
      String e = formatDate(_dates!.end, [yyyy, '-', mm, '-', dd]);
      range = 'api/noticeboard/date_filter_view/?start=$s&end=$e';
    }
    if (_only == 'Important' && range != null) {
      _listNoticesBloc
          .setSearchFilter(FilterResult(endpoint: range + '&important=true'));
      return;
    }
    if (_only != null) {
      _listNoticesBloc
          .setSearchFilter(FilterResult(endpoint: _onlyEndpoints[_only!]));
      return;
    }
    FilterResult? result;
    if (_category != null) {
      String slug = _category!.globalSlug!;
      result = FilterResult(
          endpoint: range == null
              ? slug
              : range + '&' + slug.substring(slug.indexOf('?') + 1),
          label: _category!.display);
    } else if (range != null) {
      result = FilterResult(endpoint: range);
    }
    _listNoticesBloc.setSearchFilter(result);
  }

  Future<void> _pickCategory() async {
    if (_only == 'Bookmarked')
      return _blocked('Bookmarked can\'t be combined with Category yet');
    try {
      _categories ??= await FiltersRepository().fetchAllFilters();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Couldn't load categories")));
      return;
    }
    CategoryPick? picked = await showCategorySheet(
        context, _categories!, _category,
        specials: _inCategory,
        special: _only,
        blockedSpecials: _dates != null ? {'Expired': 'Date'} : const {});
    if (picked == null) return;
    setState(() {
      _category = picked.banner;
      _only = picked.special;
    });
    _applyChipFilters();
  }

  Future<void> _pickDate() async {
    if (_only != null && _only != 'Important')
      return _blocked('$_only can\'t be combined with Date yet');
    DateChoice? choice = await showDateSheet(context, _dateLabel);
    if (choice == null) return;
    DateTime now = DateTime.now();
    DateTimeRange? range;
    String label = choice.label;
    if (choice.days != null) {
      range = DateTimeRange(
          start: now.subtract(Duration(days: choice.days!)), end: now);
    } else {
      range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(now.year - 3),
          lastDate: now,
          initialDateRange: _dates);
      if (range == null) return;
      label = formatDate(range.start, [d, ' ', M]) +
          ' – ' +
          formatDate(range.end, [d, ' ', M]);
    }
    setState(() {
      _dates = range;
      _dateLabel = label;
    });
    _applyChipFilters();
  }

  void _clearCategory() {
    setState(() {
      _category = null;
      if (_inCategory.contains(_only)) _only = null;
    });
    _applyChipFilters();
  }

  void _clearDate() {
    setState(() {
      _dates = null;
      _dateLabel = null;
    });
    _applyChipFilters();
  }

  @override
  void dispose() {
    _listNoticesBloc.disposeStreams();
    _controller!.dispose();
    super.dispose();
  }

  void pushNoticeDetail(NoticeIntro noticeIntro) {
    _listNoticesBloc.pushNoticeDetail(noticeIntro , _listNoticesBloc.dynamicNoticeList , _listNoticesBloc);
  }

  bool _handleScrollNotification(ScrollNotification scrollInfo) {
    if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
      _listNoticesBloc.loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: widget.listNoticeMetaData!.noFilters
          ? buildNoFiltersAppBar()
          : widget.listNoticeMetaData!.isSearch
              ? buildSearchBar(context)
              : buildFiltersAppBar(),
      body: widget.listNoticeMetaData!.noFilters
          ? buildListNoticesBox(height, width)
          : buildAdvanceNoticesBox(height, width),
    );
  }

  PreferredSize buildSearchBar(BuildContext context) {
    return PreferredSize(
      preferredSize:
          Size.fromHeight(!_hasQuery ? 73 : 117),
      child: SafeArea(
        child: Container(
          margin: EdgeInsets.only(bottom: 5.0),
          decoration: BoxDecoration(boxShadow: <BoxShadow>[
            BoxShadow(
                color: Colors.black54,
                blurRadius: 2.0,
                offset: Offset(0.0, 0.30))
          ], color: Colors.white),
          padding: EdgeInsets.only(top: 10.0, bottom: 10.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: Colors.black,
                      ),
                      onPressed: () {
                        navigatorKey.currentState!.pop();
                      }),
                  Expanded(
                    child: TextField(
                      onSubmitted: (String val) {
                        _listNoticesBloc.searchHandler();
                      },
                      controller: _controller,
                      keyboardType: TextInputType.name,
                      decoration: new InputDecoration(
                        border: InputBorder.none,
                        suffixIcon: StreamBuilder<Object>(
                            stream: _listNoticesBloc.isSearchingStream,
                            initialData: false,
                            builder: (context, snapshot) {
                              if (snapshot.data as bool) {
                                return IconButton(
                                  icon: Icon(
                                    Icons.clear,
                                    color: Color(0xFF5288da),
                                  ),
                                  onPressed: clearSearch,
                                );
                              }
                              return Icon(
                                Icons.search,
                                color: Color(0xFF5288da),
                              );
                            }),
                        filled: true,
                        fillColor: Color(0xFFedf4ff),
                        hintText: 'Search all notices',
                      ),
                    ),
                  ),
                  // Filter icon gives way to the chips below.
                  SizedBox(width: 16.0),
                ],
              ),
              if (_hasQuery) buildChipRow(),
            ],
          ),
        ),
      ),
    );
  }

  AppBar buildFiltersAppBar() {
    return AppBar(
      elevation: 0,
      actions: [
        IconButton(
            icon: searchIcon,
            onPressed: () {
              _listNoticesBloc.pushSearch();
            }),
      ],
      backgroundColor: globalWhiteColor,
      title: appHeading,
      automaticallyImplyLeading: false,
      leading: GestureDetector(
        onTap: () {
          _listNoticesBloc.eventSink.add(ListNoticesEvent.pushProfileEvent);
        },
        child: Center(child: buildProfilePic()),
      ),
    );
  }

  AppBar buildNoFiltersAppBar() {
    return AppBar(
      leading: IconButton(
        onPressed: () {
          navigatorKey.currentState!.pop();
        },
        icon: Icon(
          Icons.keyboard_arrow_left,
          color: Colors.black,
          size: 35.0,
        ),
      ),
      leadingWidth: 40.0,
      title: Text(widget.listNoticeMetaData!.appBarLabel,
          style: TextStyle(
              color: globalBlueColor,
              fontSize: 18.0,
              fontWeight: FontWeight.w700)),
      backgroundColor: Colors.white,
      elevation: 0,
    );
  }

  StreamBuilder<bool> buildAdvanceNoticesBox(double height, double width) {
    return StreamBuilder<bool>(
        stream: _listNoticesBloc.filterVisibilityStream,
        initialData: false,
        builder: (context, snapshot) {
          return Container(
            child: Column(
              children: [
                Expanded(
                  flex: snapshot.data! ? 1 : 0,
                  child: Visibility(
                      visible: snapshot.data!,
                      maintainState: true,
                      child: Container(
                        height: height * 0.5,
                        child: Filters(
                          onApplyFilters: widget.listNoticeMetaData!.isSearch
                              ? (FilterResult? filterResult) => _listNoticesBloc
                                  .applySearchFilters(filterResult)
                              : (FilterResult? filterResult) =>
                                  _listNoticesBloc.applyFilters(filterResult),
                          onCancel: _listNoticesBloc.toggleVisibility,
                        ),
                      )),
                ),
                Expanded(
                  flex: !snapshot.data! ? 1 : 0,
                  child: Visibility(
                    visible: !snapshot.data!,
                    maintainState: true,
                    child: Container(
                        height: height * 0.5,
                        child: buildListNoticesBox(height, width)),
                  ),
                ),
              ],
            ),
          );
        });
  }

  Container buildListNoticesBox(double height, double width) {
    return Container(
      child: RefreshIndicator(
        onRefresh: refreshNotices,
        child: Stack(children: [
          ListView(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              !widget.listNoticeMetaData!.noFilters &&
                      !widget.listNoticeMetaData!.isSearch
                  ? StreamBuilder<String?>(
                      initialData: widget.listNoticeMetaData!.appBarLabel,
                      stream: _listNoticesBloc.appBarLabelStream,
                      builder: (context, snapshot) {
                        return Container(
                          padding: EdgeInsets.only(
                              left: 19.0, right: 19.0, top: 15.0, bottom: 15.0),
                          child: Text(
                            snapshot.data!,
                            style: appLabelTxtStyle,
                          ),
                        );
                      })
                  : Container(),
              !widget.listNoticeMetaData!.noFilters &&
                      !widget.listNoticeMetaData!.isSearch
                  ? StreamBuilder<String>(
                      stream: _listNoticesBloc.unreadCountStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          if (snapshot.data == '0') return Container();
                          return GestureDetector(
                            onTap: _listNoticesBloc.pushImportantNotices,
                            child: Container(
                              margin: EdgeInsets.symmetric(horizontal: 19.0),
                              padding: EdgeInsets.symmetric(vertical: 15.0),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      impNoticesHeading,
                                      Container(
                                          padding: EdgeInsets.all(5.0),
                                          color: noticeCardColor,
                                          child: Text(
                                              snapshot.data! + ' Unread',
                                              style: unreadTxtStyle))
                                    ],
                                  ),
                                  SizedBox(height: 20.0),
                                  Container(
                                    width: width * 0.95,
                                    color: noticeInroGapContainerColor,
                                    height: 1,
                                  )
                                ],
                              ),
                            ),
                          );
                        }
                        return Container();
                      })
                  : Container(),
              Expanded(
                child: Container(
                  width: width,
                  child: StreamBuilder<PaginatedInfo?>(
                    stream: _listNoticesBloc.listNoticesStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        if (snapshot.data!.list!.length == 0)
                          return buildNoResults();
                        return buildNoticesList(snapshot, width, height);
                      } else if (snapshot.hasError) {
                        return buildErrorWidget(snapshot);
                      }
                      if (widget.listNoticeMetaData!.isSearch &&
                          _listNoticesBloc.searchQuery == '')
                        return Container();
                      return buildShimmerList(context, 3); //buildLoading();
                    },
                  ),
                ),
              )
            ],
          ),
        ]),
      ),
    );
  }

  Widget buildChipRow() {
    return Container(
      height: 34.0,
      margin: EdgeInsets.only(top: 10.0),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: buildSortPill()),
          SearchChip(
              label: _category?.display?.replaceAll(' Department', '') ??
                  (_inCategory.contains(_only) ? _only! : 'Category'),
              active: _category != null || _inCategory.contains(_only),
              enabled: _only != 'Bookmarked',
              onTap: _pickCategory,
              onClear: _clearCategory),
          SearchChip(
              label: _dateLabel ?? 'Date',
              active: _dates != null,
              enabled: _only == null || _only == 'Important',
              onTap: _pickDate,
              onClear: _clearDate),
          SearchChip(
              label: 'Bookmarked',
              active: _only == 'Bookmarked',
              toggle: true,
              enabled: (_only == null || _only == 'Bookmarked') &&
                  !_rangeOrCategory,
              onTap: () => _toggleOnly('Bookmarked')),
        ],
      ),
    );
  }

  Widget buildSortPill() {
    return StreamBuilder<SortMode>(
        stream: _listNoticesBloc.sortModeStream,
        initialData: _listNoticesBloc.sortMode,
        builder: (context, snapshot) {
          SortMode current = snapshot.data!;
          Color pillFg = _expired ? Color(0xFFB0B0B0) : globalBlueColor;
          return PopupMenuButton<SortMode>(
            enabled: !_expired,
            initialValue: current,
            onSelected: _listNoticesBloc.setSortMode,
            itemBuilder: (context) => SortMode.values
                .map((mode) => PopupMenuItem<SortMode>(
                      value: mode,
                      child: Row(
                        children: [
                          Expanded(child: Text(mode.label)),
                          if (mode == current)
                            Icon(Icons.check, size: 18, color: globalBlueColor),
                        ],
                      ),
                    ))
                .toList(),
            child: Container(
              padding: EdgeInsets.only(left: 14.0, right: 6.0),
              height: 34.0,
              decoration: BoxDecoration(
                color: _expired ? Color(0xFFF1F1F1) : globalLightBlueColor,
                borderRadius: BorderRadius.circular(17.0),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(current.label,
                      style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: pillFg)),
                  Icon(Icons.arrow_drop_down, color: pillFg),
                ],
              ),
            ),
          );
        });
  }

  FutureBuilder buildProfilePic() {
    return FutureBuilder(
        future: _authRepository.fetchProfileFromStorage(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            if (snapshot.data.picUrl != null && snapshot.data.picUrl != "") {
              return Padding(
                padding:
                    const EdgeInsets.only(left: 10.0, top: 6.0, bottom: 4.0),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(50.0),
                    child: FadeInImage.assetNetwork(
                        fit: BoxFit.fill,
                        placeholder: 'assets/images/user1.jpg',
                        image: snapshot.data.picUrl),
                  ),
                ),
              );
            } else {
              return buildNoPic();
            }
          } else if (snapshot.hasError) {
            return buildNoPic();
          }
          return buildNoPic();
        });
  }

  Container buildNoticesList(
      AsyncSnapshot snapshot, double width, double height) {
    return Container(
      width: width,
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: ListView.builder(
            itemCount: snapshot.data.hasMore
                ? snapshot.data.list.length + 1
                : snapshot.data.list.length,
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                NoticeIntro noticeIntroObj = snapshot.data.list[0];
                return buildListItem(noticeIntroObj, width, height, true);
              }
              if (index == snapshot.data.list.length) {
                return buildShimmerList(context, 1);
              }
              NoticeIntro noticeIntroObj = snapshot.data.list[index];
              return buildListItem(noticeIntroObj, width, height, false);
            }),
      ),
    );
  }

  FocusedMenuHolder buildListItem(
      NoticeIntro noticeIntroObj, double width, double height, bool isTop) {
    return FocusedMenuHolder(
      onPressed: () {
        pushNoticeDetail(noticeIntroObj);
      },
      menuWidth: MediaQuery.of(context).size.width * 0.50,
      blurSize: 5.0,
      menuItemExtent: 45,
      menuBoxDecoration: contextMenuDecoration,
      duration: Duration(milliseconds: 100),
      animateMenuItems: true,
      blurBackgroundColor: Colors.black54,
      menuOffset: 10.0,
      bottomOffsetHeight: 80.0,
      menuItems: <FocusedMenuItem>[
        // Add Each FocusedMenuItem  for Menu Options
        FocusedMenuItem(
            title: Text(bookMarkTextDecider(noticeIntroObj.starred!)),
            trailingIcon: bookMarkIconDecider(noticeIntroObj.starred!),
            onPressed: () {
              _listNoticesBloc.toggleBookMarkSink.add(noticeIntroObj);
              HapticFeedback.lightImpact();
            }),

        !noticeIntroObj.read!
            ? FocusedMenuItem(
                title: Text("Mark as Read"),
                trailingIcon: Icon(Icons.visibility),
                onPressed: () {
                  _listNoticesBloc.markReadSink.add(noticeIntroObj);
                  HapticFeedback.lightImpact();
                })
            : FocusedMenuItem(
                title: Text("Mark as unread"),
                trailingIcon: Icon(Icons.visibility_off),
                onPressed: () {
                  _listNoticesBloc.markUnreadSink.add(noticeIntroObj);
                  HapticFeedback.lightImpact();
                }),
      ],
      child: buildNoticeIntroContainer(noticeIntroObj, width, isTop),
    );
  }

  Container buildNoticeIntroContainer(
      NoticeIntro noticeIntroObj, double width, bool isTop) {
    return Container(
      color: !noticeIntroObj.read! ? globalWhiteColor : noticeReadColor,
      width: width,
      child: Padding(
        padding: !isTop
            ? EdgeInsets.only(left: 19.0, right: 19.0, top: 16.0)
            : EdgeInsets.only(left: 19.0, right: 19.0, top: 5.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                noticeIntroObj.starred!
                                    ? Padding(
                                        padding:
                                            const EdgeInsets.only(right: 5.0),
                                        child: Icon(
                                          Icons.double_arrow,
                                          color: noticeCardColor,
                                        ),
                                      )
                                    : Container(),
                                Expanded(
                                  child: Container(
                                    width: width,
                                    child: Text(noticeIntroObj.department!,
                                        overflow: TextOverflow.ellipsis,
                                        style: departmentTxtStyle),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 5.0,
                            ),
                            Container(
                              width: width,
                              child: Text(noticeIntroObj.dateCreated!,
                                  style: dateTxtStyle,
                                  overflow: TextOverflow.ellipsis),
                            )
                          ],
                        ),
                      ),
                      Padding(
                          padding: const EdgeInsets.only(left: 10.0),
                          child: GestureDetector(
                              onTap: () {
                                _listNoticesBloc.toggleBookMarkSink
                                    .add(noticeIntroObj);
                              },
                              child:
                                  bookMarkIconDecider(noticeIntroObj.starred!)))
                    ],
                  ),
                  SizedBox(
                    height: 10.0,
                  ),
                  Container(
                      width: width,
                      child: Text(noticeIntroObj.title!,
                          style: noticeTitleTxtStyle,
                          softWrap: false,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis)),
                  SizedBox(height: 16.0),
                  Center(
                    child: Container(
                      width: width * 0.95,
                      color: noticeInroGapContainerColor,
                      height: 0.3,
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
