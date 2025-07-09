import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/widgets/navigation/consistent_app_bar.dart';

class ThemeSelectorPage extends StatelessWidget {
  const ThemeSelectorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currentTheme = themeProvider.currentTheme;

    return Scaffold(
      appBar: ConsistentAppBar(
        title: 'Select Theme',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        children: [
          const Text(
            'Select a University Theme',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          // SPU Theme 1
          _buildThemeOption(
            context,
            title: 'SPU Theme 1',
            subtitle: 'Red and Orange',
            isSelected: currentTheme == ThemeType.spu1,
            onTap: () => _applyTheme(context, ThemeType.spu1),
            colors: [const Color(0xFFF26522), const Color(0xFFCD1338)],
          ),
          
          // NWU Theme 1
          _buildThemeOption(
            context,
            title: 'NWU Theme 1',
            subtitle: 'Purple and Blue',
            isSelected: currentTheme == ThemeType.nwu1,
            onTap: () => _applyTheme(context, ThemeType.nwu1),
            colors: [const Color(0xFF205487), const Color(0xFF6A097A)],
          ),
          
          // WSU Theme 1
          _buildThemeOption(
            context,
            title: 'WSU Theme 1',
            subtitle: 'Dark Grey and Light Grey',
            isSelected: currentTheme == ThemeType.wsu1,
            onTap: () => _applyTheme(context, ThemeType.wsu1),
            colors: [const Color(0xFF8E8D8F), const Color(0xFF28232A)],
          ),
          
          // VUT Theme 1
          _buildThemeOption(
            context,
            title: 'VUT Theme 1',
            subtitle: 'Navy Blue and Gold',
            isSelected: currentTheme == ThemeType.vut1,
            onTap: () => _applyTheme(context, ThemeType.vut1),
            colors: [const Color(0xFFCF8D2A), const Color(0xFF193768)],
          ),
          
          // DUT Theme 1
          _buildThemeOption(
            context,
            title: 'DUT Theme 1',
            subtitle: 'Dark Grey and Red',
            isSelected: currentTheme == ThemeType.dut1,
            onTap: () => _applyTheme(context, ThemeType.dut1),
            colors: [const Color(0xFFD2333C), const Color(0xFF363435)],
          ),
          
          // WITS Theme 1
          _buildThemeOption(
            context,
            title: 'WITS Theme 1',
            subtitle: 'Blue and Gold',
            isSelected: currentTheme == ThemeType.wits1,
            onTap: () => _applyTheme(context, ThemeType.wits1),
            colors: [const Color(0xFF927145), const Color(0xFF16307F)],
          ),

          // CPUT Theme 1
          _buildThemeOption(
            context,
            title: 'CPUT Theme 1',
            subtitle: 'Blue and Light Blue',
            isSelected: currentTheme == ThemeType.cput1,
            onTap: () => _applyTheme(context, ThemeType.cput1),
            colors: [const Color(0xFF0099CF), const Color(0xFF213C8B)],
          ),
          
          // CUT Theme 1
          _buildThemeOption(
            context,
            title: 'CUT Theme 1',
            subtitle: 'Red and Blue',
            isSelected: currentTheme == ThemeType.cut1,
            onTap: () => _applyTheme(context, ThemeType.cut1),
            colors: [const Color(0xFF20629A), const Color(0xFFA70E13)],
          ),
          
          // UCT Theme 1
          _buildThemeOption(
            context,
            title: 'UCT Theme 1',
            subtitle: 'Black and Blue',
            isSelected: currentTheme == ThemeType.uct1,
            onTap: () => _applyTheme(context, ThemeType.uct1),
            colors: [const Color(0xFF0090D0), const Color(0xFF231F20)],
          ),

          // UP Theme 1
          _buildThemeOption(
            context,
            title: 'UP Theme 1',
            subtitle: 'Blue and Gold',
            isSelected: currentTheme == ThemeType.up1,
            onTap: () => _applyTheme(context, ThemeType.up1),
            colors: [const Color(0xFFEFAB02), const Color(0xFF003AE9)],
          ),
          
          // UJ Theme 1
          _buildThemeOption(
            context,
            title: 'UJ Theme 1',
            subtitle: 'Orange Shades',
            isSelected: currentTheme == ThemeType.uj1,
            onTap: () => _applyTheme(context, ThemeType.uj1),
            colors: [const Color(0xFFBF4200), const Color(0xFFF2651C)],
          ),
          
          // UL Theme 1
          _buildThemeOption(
            context,
            title: 'UL Theme 1',
            subtitle: 'Gold and Blue',
            isSelected: currentTheme == ThemeType.ul1,
            onTap: () => _applyTheme(context, ThemeType.ul1),
            colors: [const Color(0xFF2156A5), const Color(0xFFC7A93F)],
          ),
          
          // UFS Theme 1
          _buildThemeOption(
            context,
            title: 'UFS Theme 1',
            subtitle: 'Navy Blue and Red',
            isSelected: currentTheme == ThemeType.ufs1,
            onTap: () => _applyTheme(context, ThemeType.ufs1),
            colors: [const Color(0xFFC41130), const Color(0xFF001D63)],
          ),
          
          // UWC Theme 1
          _buildThemeOption(
            context,
            title: 'UWC Theme 1',
            subtitle: 'Navy Blue and Gold',
            isSelected: currentTheme == ThemeType.uwc1,
            onTap: () => _applyTheme(context, ThemeType.uwc1),
            colors: [const Color(0xFFBEAA75), const Color(0xFF09195C)],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    required List<Color> colors,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Theme Color Preview
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
              // Theme Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Selected Indicator
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _applyTheme(BuildContext context, ThemeType themeType) async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    
    // Show loading indicator
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Applying theme...'),
        duration: Duration(seconds: 1),
      ),
    );
    
    // Apply the selected university theme
    await themeProvider.applyHardcodedTheme(themeType);
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Theme applied'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }
}
