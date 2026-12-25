import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/member.dart';
import '../services/api_service.dart';
import '../services/directory_service.dart';

class NetworkTreeScreen extends StatefulWidget {
  const NetworkTreeScreen({super.key});

  @override
  State<NetworkTreeScreen> createState() => _NetworkTreeScreenState();
}

class _NetworkTreeScreenState extends State<NetworkTreeScreen> {
  CampusTreeSummary? _tree;
  PaginatedMembersResult? _pageResult;
  bool _loadingTree = true;
  bool _loadingMembers = true;
  bool _usingLiveApi = false;

  String _selectedDept = 'ALL';
  int? _selectedYear;
  String _searchQuery = '';
  int _page = 1;
  static const int _pageSize = 25;
  final Set<String> _expandedDepts = {'ECE', 'CSE'};

  Timer? _debounce;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadTree();
    _loadMembers(resetPage: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTree() async {
    setState(() => _loadingTree = true);
    final remote = await ApiService.fetchMembersTree();
    if (!mounted) return;
    if (remote != null) {
      setState(() {
        _tree = remote;
        _usingLiveApi = true;
        _loadingTree = false;
      });
    } else {
      final local = LocalDirectoryService.getTreeSummary();
      setState(() {
        _tree = local;
        _usingLiveApi = false;
        _loadingTree = false;
      });
    }
  }

  Future<void> _loadMembers({bool resetPage = false}) async {
    if (resetPage) _page = 1;
    setState(() => _loadingMembers = true);

    final remote = await ApiService.fetchMembers(
      page: _page,
      limit: _pageSize,
      query: _searchQuery,
      department: _selectedDept,
      year: _selectedYear,
    );

    if (!mounted) return;
    if (remote != null) {
      setState(() {
        _pageResult = remote;
        _usingLiveApi = true;
        _loadingMembers = false;
      });
    } else {
      final local = LocalDirectoryService.queryMembers(
        page: _page,
        limit: _pageSize,
        query: _searchQuery,
        department: _selectedDept,
        year: _selectedYear,
      );
      setState(() {
        _pageResult = local;
        _usingLiveApi = false;
        _loadingMembers = false;
      });
    }
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      _searchQuery = val;
      _loadMembers(resetPage: true);
    });
  }

  void _selectFilter(String dept, int? year) {
    setState(() {
      _selectedDept = dept;
      _selectedYear = year;
    });
    _loadMembers(resetPage: true);
  }

  @override
  Widget build(BuildContext context) {
    final tree = _tree;
    return Scaffold(
      backgroundColor: AppPalette.background,
      appBar: AppBar(
        backgroundColor: AppPalette.surfaceWhite,
        elevation: 0,
        title: Text('Enrolled Students', style: AppFonts.heading(size: 18)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppPalette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh list',
            icon: const Icon(Icons.refresh_rounded, color: AppPalette.primaryIndigo),
            onPressed: () {
              _loadTree();
              _loadMembers();
            },
          ),
        ],
      ),
      body: _loadingTree || tree == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await _loadTree();
                await _loadMembers();
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  // 1. Capacity & Network Summary Card
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppPalette.indigoNavy,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppPalette.primaryIndigo.withValues(alpha: 0.22),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    tree.campusName,
                                    style: AppFonts.cardTitle(size: 16, color: Colors.white),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (_usingLiveApi
                                            ? AppPalette.trustEmerald
                                            : const Color(0xFFF59E0B))
                                        .withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _usingLiveApi ? 'LIVE SQLITE API' : 'OFFLINE DIRECTORY',
                                    style: AppFonts.monoBadge(
                                      size: 9.5,
                                      color: _usingLiveApi
                                          ? const Color(0xFF6EE7B7)
                                          : const Color(0xFFFCD34D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _statPill('MEMBERS', '${tree.totalMembers} / ${tree.maxCapacity}'),
                                const SizedBox(width: 8),
                                _statPill('VERIFIED', '${tree.verifiedMembers}'),
                                const SizedBox(width: 8),
                                _statPill('AVG TRUST', '${tree.avgTrustScore}%'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: tree.utilization,
                                minHeight: 7,
                                backgroundColor: Colors.white.withValues(alpha: 0.2),
                                valueColor: const AlwaysStoppedAnimation(Color(0xFF6EE7B7)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Campus → ${tree.departments.length} Departments → 4 Years → ${tree.totalMembers} Enrolled Students',
                              style: AppFonts.body(size: 11, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 2. Expandable Department -> Year Tree Card
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppPalette.surfaceWhite,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppPalette.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Departments & Years', style: AppFonts.cardTitle(size: 14.5)),
                                if (_selectedDept != 'ALL' || _selectedYear != null)
                                  TextButton(
                                    onPressed: () => _selectFilter('ALL', null),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      'Clear filter',
                                      style: AppFonts.body(
                                        size: 11.5,
                                        color: AppPalette.primaryIndigo,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...tree.departments.map((dept) => _buildDeptNode(dept)),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Search Bar & Active Filter Chip
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppPalette.surfaceWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppPalette.borderLight),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              style: AppFonts.body(size: 13.5, color: AppPalette.textPrimary),
                              decoration: InputDecoration(
                                icon: const Icon(Icons.search_rounded, color: AppPalette.textSecondary),
                                hintText: 'Search students by name, roll no, email...',
                                hintStyle: AppFonts.body(size: 12.5),
                                border: InputBorder.none,
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 18),
                                        onPressed: () {
                                          _searchController.clear();
                                          _onSearchChanged('');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  _selectedDept == 'ALL'
                                      ? 'Showing all departments (${_pageResult?.total ?? 0})'
                                      : 'Filter: $_selectedDept${_selectedYear != null ? " • Year $_selectedYear" : ""} (${_pageResult?.total ?? 0})',
                                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_pageResult != null)
                                Text(
                                  'Page ${_pageResult!.page} / ${_pageResult!.totalPages}',
                                  style: AppFonts.monoBadge(size: 10.5, color: AppPalette.primaryIndigo),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 4. Paginated Members List
                  if (_loadingMembers)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (_pageResult == null || _pageResult!.members.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            'No matching verified members found.',
                            style: AppFonts.body(size: 13),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => _buildMemberTile(_pageResult!.members[i]),
                          childCount: _pageResult!.members.length,
                        ),
                      ),
                    ),

                  // 5. Pagination Controls
                  if (_pageResult != null && _pageResult!.totalPages > 1)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _page > 1
                                  ? () {
                                      setState(() => _page--);
                                      _loadMembers();
                                    }
                                  : null,
                              icon: const Icon(Icons.chevron_left_rounded, size: 18),
                              label: const Text('Prev'),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              '${_pageResult!.page} / ${_pageResult!.totalPages}',
                              style: AppFonts.monoBadge(size: 12, color: AppPalette.textPrimary),
                            ),
                            const SizedBox(width: 14),
                            OutlinedButton.icon(
                              onPressed: _page < _pageResult!.totalPages
                                  ? () {
                                      setState(() => _page++);
                                      _loadMembers();
                                    }
                                  : null,
                              icon: const Icon(Icons.chevron_right_rounded, size: 18),
                              label: const Text('Next'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _statPill(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppFonts.monoBadge(size: 8.5, color: Colors.white70)),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppFonts.cardTitle(size: 12.5, color: Colors.white),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeptNode(DepartmentNode dept) {
    final isExpanded = _expandedDepts.contains(dept.code);
    final isDeptSelected = _selectedDept == dept.code && _selectedYear == null;
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() {
              if (isExpanded) {
                _expandedDepts.remove(dept.code);
              } else {
                _expandedDepts.add(dept.code);
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: isDeptSelected ? AppPalette.indigoSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isExpanded ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_right_rounded,
                  size: 18,
                  color: AppPalette.textSecondary,
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => _selectFilter(dept.code, null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDeptSelected ? AppPalette.primaryIndigo : AppPalette.indigoSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      dept.code,
                      style: AppFonts.monoBadge(
                        size: 10.5,
                        color: isDeptSelected ? Colors.white : AppPalette.primaryIndigo,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dept.name,
                    style: AppFonts.body(size: 12, color: AppPalette.textPrimary, weight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${dept.count} • ${dept.avgTrustScore}%',
                  style: AppFonts.monoBadge(size: 10, color: AppPalette.emeraldDark),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2, bottom: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: dept.years.map((y) {
                final selected = _selectedDept == dept.code && _selectedYear == y.year;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _selectFilter(dept.code, y.year),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: selected ? AppPalette.emeraldDark : AppPalette.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? AppPalette.emeraldDark : AppPalette.borderLight,
                      ),
                    ),
                    child: Text(
                      'Yr ${y.year}: ${y.count}',
                      style: AppFonts.monoBadge(
                        size: 10,
                        color: selected ? Colors.white : AppPalette.textPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildMemberTile(CampusMember m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.borderLight),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: m.isVerified ? AppPalette.indigoSoft : AppPalette.background,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                m.initials,
                style: AppFonts.brandDisplay(
                  size: 12.5,
                  color: m.isVerified ? AppPalette.primaryIndigo : AppPalette.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        m.fullName,
                        style: AppFonts.body(size: 13, weight: FontWeight.w700, color: AppPalette.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (m.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded, size: 13, color: AppPalette.emeraldDark),
                    ],
                  ],
                ),
                Text(
                  '${m.rollNumber} • ${m.department} Yr ${m.year}',
                  style: AppFonts.monoBadge(size: 9.8, color: AppPalette.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppPalette.emeraldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${m.trustScore}%',
              style: AppFonts.monoBadge(size: 10.5, color: AppPalette.emeraldDark),
            ),
          ),
        ],
      ),
    );
  }
}
