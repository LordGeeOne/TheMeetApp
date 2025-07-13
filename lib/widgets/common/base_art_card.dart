import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';

class BaseArtCard extends StatefulWidget {
  final bool isSearchVisible;
  final TextEditingController searchController;
  final String searchQuery;
  final Function(String) onSearch;
  final VoidCallback onClearSearch;
  final VoidCallback onToggleSearch;
  final Function(double)? onCollapse;
  final AnimationController? externalCollapseController;
  final Widget Function() buildViewSwitcher;
  final Widget Function() buildFilters;
  final String searchHint;
  
  const BaseArtCard({
    super.key,
    required this.isSearchVisible,
    required this.searchController,
    required this.searchQuery,
    required this.onSearch,
    required this.onClearSearch,
    required this.onToggleSearch,
    required this.buildViewSwitcher,
    required this.buildFilters,
    required this.searchHint,
    this.onCollapse,
    this.externalCollapseController,
  });

  @override
  State<BaseArtCard> createState() => BaseArtCardState();
}

class BaseArtCardState extends State<BaseArtCard> with TickerProviderStateMixin {
  bool _isFiltersExpanded = false;
  late AnimationController _collapseController;
  late Animation<double> _collapseAnimation;
  double _collapseValue = 0.0;

  @override
  void initState() {
    super.initState();
    _collapseController = widget.externalCollapseController ?? AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _collapseAnimation = CurvedAnimation(
      parent: _collapseController,
      curve: Curves.easeInOut,
    );
    
    _collapseAnimation.addListener(() {
      setState(() {
        _collapseValue = _collapseAnimation.value;
      });
      widget.onCollapse?.call(_collapseValue);
    });
  }

  @override
  void dispose() {
    if (widget.externalCollapseController == null) {
      _collapseController.dispose();
    }
    super.dispose();
  }

  Widget _buildSearchBar() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1,
        ),
        color: Colors.white.withOpacity(0.1),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 8),
            child: Icon(
              Icons.search,
              color: Colors.white.withOpacity(0.7),
              size: 20,
            ),
          ),
          Expanded(
            child: TextField(
              controller: widget.searchController,
              onChanged: widget.onSearch,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                hintStyle: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                  height: 1.4,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                filled: false,
                fillColor: Colors.transparent,
              ),
            ),
          ),
          if (widget.searchQuery.isNotEmpty)
            IconButton(
              icon: Icon(
                Icons.clear,
                color: Colors.white.withOpacity(0.7),
                size: 18,
              ),
              onPressed: widget.onClearSearch,
              visualDensity: VisualDensity.compact,
            ),
          Container(
            height: 24,
            width: 1,
            color: Colors.white.withOpacity(0.3),
            margin: const EdgeInsets.symmetric(horizontal: 8),
          ),
          GestureDetector(
            onTap: () => setState(() => _isFiltersExpanded = !_isFiltersExpanded),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Filters',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isFiltersExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: Colors.white.withOpacity(0.7),
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: Provider.of<ThemeProvider>(context)
                .currentCustomTheme
                ?.getLinearGradient('Cards', 'Home Card') ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
            ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32 * (1 - _collapseValue)),
          bottomRight: Radius.circular(32 * (1 - _collapseValue)),
        ),
      ),
      child: AnimatedOpacity(
        opacity: 1.0 - (_collapseValue * 0.95),
        duration: const Duration(milliseconds: 300),
        child: Padding(
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            top: 20 * (1 - _collapseValue * 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isSearchVisible && _collapseValue < 0.8) 
                _buildSearchBar(),
              if (_isFiltersExpanded && _collapseValue < 0.6) 
                widget.buildFilters(),
              if (_collapseValue < 0.5) ...[
                widget.buildViewSwitcher(),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
