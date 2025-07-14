import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/pages/meet_details/meet_details_page.dart';
import '../../widgets/meet_cards/meet_card.dart';

class ListViewScreen extends StatefulWidget {
  final String searchQuery;
  final String selectedType;
  final DateTime? selectedDate;
  final List<Meet> meets;

  const ListViewScreen({
    super.key,
    required this.meets,
    this.searchQuery = '',
    this.selectedType = 'All',
    this.selectedDate,
  });

  @override
  State<ListViewScreen> createState() => _ListViewScreenState();
}

class _ListViewScreenState extends State<ListViewScreen> {
  final int _itemsPerPage = 10;
  int _currentPage = 0;
  bool _isLoadingMore = false;
  bool _hasMoreItems = true;
  List<Meet> _displayedMeets = [];

  @override
  void initState() {
    super.initState();
    _loadMoreMeets();
  }

  @override
  void didUpdateWidget(ListViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.meets != oldWidget.meets ||
        widget.searchQuery != oldWidget.searchQuery ||
        widget.selectedType != oldWidget.selectedType ||
        widget.selectedDate != oldWidget.selectedDate) {
      _resetPagination();
      _loadMoreMeets();
    }
  }

  void _loadMoreMeets() {
    if (_isLoadingMore || !_hasMoreItems) return;
    
    setState(() {
      _isLoadingMore = true;
    });
    
    final filteredMeets = _getFilteredMeets();
    

    
    final start = _currentPage * _itemsPerPage;
    final end = start + _itemsPerPage;
    
    if (start >= filteredMeets.length) {
      setState(() {
        _isLoadingMore = false;
      });
      return;
    }
    
    setState(() {
      _displayedMeets.addAll(
        filteredMeets.sublist(start, math.min(end, filteredMeets.length))
      );
      _currentPage++;
      _isLoadingMore = false;
      
      // Check if all items are loaded
      if (_displayedMeets.length >= filteredMeets.length) {
        _hasMoreItems = false;
      }
    });
  }

  void _resetPagination() {
    setState(() {
      _currentPage = 0;
      _hasMoreItems = true;
      _isLoadingMore = false;
      _displayedMeets = [];
    });
  }

  List<Meet> _getFilteredMeets() {
    return widget.meets.where((meet) {
      // Filter by search query
      if (widget.searchQuery.isNotEmpty) {
        final query = widget.searchQuery.toLowerCase();
        if (!meet.title.toLowerCase().contains(query) &&
            !meet.description.toLowerCase().contains(query) &&
            !meet.location.toLowerCase().contains(query)) {
          return false;
        }
      }

      // Filter by type
      if (widget.selectedType != 'All' &&
          meet.type.toLowerCase() != widget.selectedType.toLowerCase()) {
        return false;
      }

      // Filter by date
      if (widget.selectedDate != null) {
        final meetDate = DateTime(
          meet.time.year,
          meet.time.month,
          meet.time.day,
        );
        final selectedDate = DateTime(
          widget.selectedDate!.year,
          widget.selectedDate!.month,
          widget.selectedDate!.day,
        );
        if (meetDate != selectedDate) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  void _onMeetTapped(BuildContext context, Meet meet) async {
    // First navigate to the details page
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MeetDetailScreen(meetId: meet.id),
      ),
    );

    // After returning from details page, refresh the meets list
    if (mounted) {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      await meetProvider.refreshMeets();
      await meetProvider.fetchAllMeetsFromDatabase();
      _resetPagination();
      _loadMoreMeets();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userId = authProvider.user?.uid ?? '';

    if (_displayedMeets.isEmpty && !_isLoadingMore) {
      return Container(
        color: Colors.white,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'No meets found',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: Colors.white,
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _resetPagination();
            _loadMoreMeets();
          });
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (!_isLoadingMore &&
                _hasMoreItems &&
                scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
              _loadMoreMeets();
            }
            return false; // Allow parent to handle scroll
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: _displayedMeets.length + (_hasMoreItems ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= _displayedMeets.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final meet = _displayedMeets[index];
              final authProvider = Provider.of<AuthProvider>(context);
              return MeetCard(
                meet: meet,
                userId: authProvider.user?.uid,
                onTap: () => _onMeetTapped(context, meet),
              );
            },
          ),
        ),
      ),
    );
  }
}
