import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/safe_button_provider.dart';
import '../models/safe_button.dart';
import '../models/meet.dart';
import '../utils/safewalk_debug_helper.dart';
import '../widgets/safewalk_status_widget.dart';

class SafeModuleScreen extends StatefulWidget {
  const SafeModuleScreen({super.key});

  @override
  State<SafeModuleScreen> createState() => _SafeModuleScreenState();
}

class _SafeModuleScreenState extends State<SafeModuleScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _buttonNameController = TextEditingController();
  // Stub: GlobalSafeWalkMonitor is replaced with a placeholder
  // final _monitor = GlobalSafeWalkMonitor();
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _buttonNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safe Module'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Setup', icon: Icon(Icons.add_circle_outline)),
            Tab(text: 'Manage', icon: Icon(Icons.settings)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSetupTab(),
          _buildManageTab(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SafeWalkDebugHelper.createDebugFAB(context),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            onPressed: _testStatusFeedback,
            backgroundColor: Colors.orangeAccent,
            tooltip: 'Test status feedback',
            child: const Icon(Icons.warning_amber),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSetupTab() {
    return Consumer<SafeButtonProvider>(
      builder: (context, provider, child) {
        final buttonCount = provider.safeButtons.length;
        final canAddMore = buttonCount < 3;  // Limit to 3 buttons
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status widget for testing
              const Padding(
                padding: EdgeInsets.only(bottom: 16.0),
                child: SafeWalkStatusWidget(mini: false),
              ),
              
              // Info card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Safe Button Setup',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Configure up to 3 safe buttons for emergency situations.',
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      LinearProgressIndicator(
                        value: buttonCount / 3,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          buttonCount < 3 ? Colors.blue : Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$buttonCount of 3 buttons configured',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Button setup section
              if (canAddMore) ...[
                TextField(
                  controller: _buttonNameController,
                  decoration: const InputDecoration(
                    labelText: 'Button Name',
                    hintText: 'Enter a name for your safe button',
                    border: OutlineInputBorder(),
                  ),
                  enabled: !provider.isRecordingButton,
                ),
                const SizedBox(height: 16),
                  ElevatedButton.icon(
                  onPressed: provider.isRecordingButton
                      ? null
                      : () async {
                          setState(() {}); // Trigger rebuild to show loading state
                          await _startButtonSetup(provider);
                        },
                  icon: const Icon(Icons.add),
                  label: Text(
                    provider.isRecordingButton
                        ? 'Recording...'
                        : 'Add New Button',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: provider.isRecordingButton ? Colors.orange : null,
                  ),
                ),                if (provider.isRecordingButton) ...[
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: provider.remainingTime / provider.recordingTimeout,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.orange),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.touch_app, color: Colors.grey[600], size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Press the button you want to use...',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            Text(
                              'Press Volume Up/Down or connected Bluetooth buttons',
                              style: TextStyle(color: Colors.grey[400], fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${provider.remainingTime} seconds remaining',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  
                  // Debug actions
                  const SizedBox(height: 16),
                  const Divider(),
                  const Text(
                    'DEBUG OPTIONS',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _forceCompleteRecording(provider, "volume_up", "volume"),
                          child: const Text("Force Vol Up"),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _forceCompleteRecording(provider, "volume_down", "volume"),
                          child: const Text("Force Vol Down"),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildManageTab() {
    return Consumer<SafeButtonProvider>(
      builder: (context, provider, child) {
        if (provider.safeButtons.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_circle_outline,
                  size: 48,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No safe buttons configured',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _tabController.animateTo(0),
                  child: const Text('Add a button'),
                ),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: provider.safeButtons.length,
          itemBuilder: (context, index) {
            final button = provider.safeButtons[index];
            return Card(
              child: ListTile(
                leading: Icon(
                  button.wasRecentlyTriggered()
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  color: button.wasRecentlyTriggered()
                      ? Colors.orange
                      : Colors.green,
                ),
                title: Text(button.name),
                subtitle: Text(_getButtonDescription(button)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _showDeleteConfirmation(context, provider, button),
                ),
              ),
            );
          },
        );
      },
    );
  }
  Future<void> _startButtonSetup(SafeButtonProvider provider) async {
    final name = _buttonNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a name for the button'),
        ),
      );
      return;
    }
    
    try {
      await provider.startRecording(name);
      _buttonNameController.clear();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ready to record! Press the button you want to use...'),
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start recording: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _showDeleteConfirmation(BuildContext context, SafeButtonProvider provider, SafeButton button) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Safe Button?'),
        content: Text('Are you sure you want to delete "${button.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteButton(button.id);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _getButtonDescription(SafeButton button) {
    switch (button.action) {
      case 'volume_up':
        return 'Volume Up button';
      case 'volume_down':
        return 'Volume Down button';
      case 'power':
        return 'Power button';
      default:
        return 'Custom button';
    }
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Safe Module Help'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'About Safe Buttons',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Safe buttons are physical buttons on your device that can be used to trigger emergency alerts during SafeWalk meetings.',
              ),
              SizedBox(height: 16),
              Text(
                'Setup Instructions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '1. Go to the Setup tab\n'
                '2. Enter a name for your button\n'
                '3. Press "Add New Button"\n'
                '4. When prompted, press the physical button you want to use\n'
                '5. Your button will be saved automatically',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  /// Debug method to force-complete a button recording
  void _forceCompleteRecording(SafeButtonProvider provider, String action, String type) {
    if (!provider.isRecordingButton || provider.recordingName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not currently recording a button'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    try {
      // Simulate button press event manually
      provider.simulateButtonPress(action, type);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Simulated $action button press'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to simulate button press: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Test function to simulate a panic button press
  void _testStatusFeedback() async {
    final safeButtonProvider = Provider.of<SafeButtonProvider>(context, listen: false);
    if (safeButtonProvider.safeButtons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No safe buttons configured')),
      );
      return;
    }
    
    final testButton = safeButtonProvider.safeButtons.first;
    final testMeet = Meet(
      id: 'test-meet',
      title: 'Test SafeWalk',
      description: 'Test meet for status feedback',
      time: DateTime.now(),
      type: 'SafeWalk',
      location: 'Test Location',
      latitude: 0,
      longitude: 0,
      creatorId: 'test',
      participantIds: ['test'],
      maxParticipants: 10,
      imageUrl: '',
      chatId: 'test',
    );
    
    // Stub: Start monitoring for the test meet
    // _monitor.startMonitoring(testMeet);
    print('Test monitoring started (stubbed)');
    
    // Stub: Trigger the panic button
    // await _monitor.handlePanicTrigger(testButton, testMeet.id);
    print('Test panic button triggered (stubbed)');
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Test panic button triggered. Check home screen for feedback.'),
        duration: Duration(seconds: 3),
      ),
    );
  }
}