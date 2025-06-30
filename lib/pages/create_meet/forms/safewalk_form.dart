import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/services/campus_location_service.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Style guide constants
const Color primaryBlue = Color(0xFF667eea);
const Color purpleAccent = Color(0xFF764ba2);
const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);

const TextStyle headerLarge = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.bold,
  color: Colors.white,
  height: 1.2,
);

class SafeWalkForm extends StatefulWidget {
  const SafeWalkForm({super.key});

  @override
  State<SafeWalkForm> createState() => _SafeWalkFormState();
}

class _SafeWalkFormState extends State<SafeWalkForm> {
  final _formKey = GlobalKey<FormState>();
  String _description = '';
  String? _startLocation;
  String? _endLocation;
  int _maxParticipants = 5;
  bool _isSubmitting = false;
  bool _notifySecurity = true;
  bool _enableEmergencyAlerts = true;

  // SPU campus locations - use the service
  final List<String> _campusLocations = CampusLocationService.campusLocations;

  // Time defaults - current date and 15 minutes from now
  DateTime _meetDate = DateTime.now();
  late TimeOfDay _meetTime;

  // Add route validation state
  Map<String, dynamic>? _routeValidation;
  bool _showRouteInfo = false;

  @override
  void initState() {
    super.initState();
    // Initialize time to 15 minutes from now
    final now = DateTime.now();
    _meetTime = TimeOfDay(
      hour: (now.hour + ((now.minute + 15) ~/ 60)) % 24,
      minute: (now.minute + 15) % 60
    );
  }

  String _generateTitle() {
    if (_startLocation == null || _endLocation == null) {
      return 'SafeWalk';
    }
    return 'SafeWalk from $_startLocation to $_endLocation';
  }

  // Validate and show route information
  void _validateRoute() {
    if (_startLocation != null && _endLocation != null) {
      setState(() {
        _routeValidation = CampusLocationService.validateSafeWalkRoute(
          _startLocation!,
          _endLocation!,
          DateTime(
            _meetDate.year,
            _meetDate.month,
            _meetDate.day,
            _meetTime.hour,
            _meetTime.minute,
          ),
        );
        _showRouteInfo = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Container(
        decoration: const BoxDecoration(
          gradient: primaryGradient,
        ),
        child: Stack(
          children: [
            // Decorative background elements
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.1),
                ),
              ),
            ),
            Positioned(
              bottom: 100,
              left: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            // Header section
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back_ios,
                          color: Colors.white,
                          size: 18,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        'SafeWalk',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Content container
            Container(
              margin: const EdgeInsets.only(top: 120),
              height: MediaQuery.of(context).size.height - 120,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle bar
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      // SafeWalk header with security notice
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red.withOpacity(0.3)),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.security, color: Colors.red, size: 24),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'SPU CAMPUS SECURITY SERVICE',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Security will be notified of your route and will monitor your progress in real-time.',
                              style: TextStyle(fontSize: 14, height: 1.4),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'EMERGENCY: Press power button 5 times to send a panic alert during your walk.',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Location section
                      _buildSectionHeader('Route Information'),
                      
                      // Start location dropdown
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Starting Location *',
                            prefixIcon: Icon(Icons.location_on, color: Colors.red),
                            border: OutlineInputBorder(borderSide: BorderSide.none),
                            filled: true,
                            fillColor: Colors.transparent,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          value: _startLocation,
                          hint: const Text('Select starting point'),
                          isExpanded: true,
                          items: _campusLocations.map((location) => 
                            DropdownMenuItem(
                              value: location,
                              child: Text(location),
                            )
                          ).toList(),
                          onChanged: (value) {
                            setState(() {
                              _startLocation = value;
                            });
                            _validateRoute();
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select a starting location';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // End location dropdown
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Destination *',
                            prefixIcon: Icon(Icons.flag, color: Colors.red),
                            border: OutlineInputBorder(borderSide: BorderSide.none),
                            filled: true,
                            fillColor: Colors.transparent,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          value: _endLocation,
                          hint: const Text('Select destination'),
                          isExpanded: true,
                          items: _campusLocations.map((location) => 
                            DropdownMenuItem(
                              value: location,
                              child: Text(location),
                            )
                          ).toList(),
                          onChanged: (value) {
                            setState(() {
                              _endLocation = value;
                            });
                            _validateRoute();
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select your destination';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Route validation information
                      if (_showRouteInfo && _routeValidation != null)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.info, color: Colors.blue, size: 20),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Route Information',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Estimated time: ${_routeValidation!['estimatedDuration']} minutes',
                                    style: TextStyle(color: Colors.grey[700]),
                                  ),
                                ],
                              ),
                              if (_routeValidation!['warnings'].isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ...(_routeValidation!['warnings'] as List<String>).map(
                                  (warning) => Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.warning_amber, size: 16, color: Colors.orange),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          warning,
                                          style: TextStyle(color: Colors.orange[800], fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (_routeValidation!['recommendations'].isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ...(_routeValidation!['recommendations'] as List<String>).map(
                                  (rec) => Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.lightbulb_outline, size: 16, color: Colors.green),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          rec,
                                          style: TextStyle(color: Colors.green[800], fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      
                      // Additional notes
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Additional Notes',
                            hintText: 'Any specific details or concerns (optional)',
                            border: OutlineInputBorder(borderSide: BorderSide.none),
                            filled: true,
                            fillColor: Colors.transparent,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          maxLines: 2,
                          onChanged: (value) => _description = value,
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      _buildSectionHeader('Date & Time'),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          title: const Text('Date'),
                          subtitle: Text(
                            '${_meetDate.day}/${_meetDate.month}/${_meetDate.year}',
                          ),
                          trailing: const Icon(Icons.calendar_today, color: Colors.red),
                          onTap: () async {
                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: _meetDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 7)),
                            );
                            if (pickedDate != null) {
                              setState(() {
                                _meetDate = pickedDate;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          title: const Text('Time'),
                          subtitle: Text(_meetTime.format(context)),
                          trailing: const Icon(Icons.access_time, color: Colors.red),
                          onTap: () async {
                            final pickedTime = await showTimePicker(
                              context: context,
                              initialTime: _meetTime,
                            );
                            if (pickedTime != null) {
                              setState(() {
                                _meetTime = pickedTime;
                              });
                            }
                          },
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      _buildSectionHeader('Group Size'),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Maximum Participants: $_maxParticipants',
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _maxParticipants.toDouble(),
                              min: 1,
                              max: 10,
                              divisions: 9,
                              activeColor: Colors.red,
                              label: _maxParticipants.toString(),
                              onChanged: (value) {
                                setState(() {
                                  _maxParticipants = value.round();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      _buildSectionHeader('Security Features'),
                      
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Notify Campus Security'),
                              subtitle: const Text('Security will be alerted of your route and status'),
                              value: _notifySecurity,
                              activeColor: Colors.red,
                              onChanged: (value) {
                                setState(() {
                                  _notifySecurity = value;
                                });
                              },
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Enable Emergency Alerts'),
                              subtitle: const Text('Press power button 5 times to send panic alert'),
                              value: _enableEmergencyAlerts,
                              activeColor: Colors.red,
                              onChanged: (value) {
                                setState(() {
                                  _enableEmergencyAlerts = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Preview: ${_generateTitle()}',
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Create Button
                      Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.red, Color(0xFFD32F2F)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.3),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.0,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Create SafeWalk',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          'SPU Campus security: 0800-SAFETY (0800-723389)',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSubmitting = true;
    });
    
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId == null) {
        throw Exception('You need to be logged in to create a SafeWalk');
      }
      
      final supabaseUser = Supabase.instance.client.auth.currentUser;
      if (supabaseUser == null) {
        throw Exception('Please sign in to create a SafeWalk');
      }

      final meetDateTime = DateTime(
        _meetDate.year,
        _meetDate.month,
        _meetDate.day,
        _meetTime.hour,
        _meetTime.minute,
      );
      
      // Validate time
      final now = DateTime.now();
      if (meetDateTime.isBefore(now.add(const Duration(minutes: 5)))) {
        throw Exception('SafeWalk time must be at least 5 minutes in the future');
      }
      if (meetDateTime.isAfter(now.add(const Duration(hours: 24)))) {
        throw Exception('SafeWalk cannot be scheduled more than 24 hours in advance');
      }
      
      final title = _generateTitle();
      
      print('Creating SafeWalk meet...');
      String? meetId;
      int retries = 0;
      const maxRetries = 3;
      
      while (meetId == null && retries < maxRetries) {
        try {
          meetId = await databaseService.createMeet(
            type: 'SafeWalk',
            title: title,
            description: _description.isEmpty ? 'Campus SafeWalk route' : _description,
            meetTime: meetDateTime,
            location: {
              'address': 'From $_startLocation to $_endLocation',
              'latitude': -26.1086,
              'longitude': 28.0567,
            },
            maxParticipants: _maxParticipants,
            requirements: {
              'securityNotification': _notifySecurity,
              'emergencyAlertsEnabled': _enableEmergencyAlerts,
            },
            creatorId: userId,
          );
          
          if (meetId != null) {
            // Wait a short time to ensure the meet is available in the database
            await Future.delayed(const Duration(milliseconds: 500));
            print('Meet created successfully with ID: $meetId');
          }
        } catch (e) {
          print('Retry $retries: Failed to create meet, waiting...');
          await Future.delayed(const Duration(milliseconds: 500));
          retries++;
          
          if (retries >= maxRetries) {
            throw Exception('Failed to create SafeWalk after $maxRetries attempts');
          }
        }
      }
      
      if (meetId == null) {
        throw Exception('Failed to create SafeWalk');
      }
      
      // Create chat for the meet
      print('Creating chat for meet $meetId...');
      final meet = Meet(
        id: meetId,
        type: 'SafeWalk',
        title: title,
        description: _description,
        time: meetDateTime,
        maxParticipants: _maxParticipants,
        participantIds: [userId],
        creatorId: userId,
        latitude: -26.1086,
        longitude: 28.0567,
        location: 'From $_startLocation to $_endLocation',
        imageUrl: '', // Required but not used for SafeWalk
      );
      
      final chatService = ServiceLocator.chatService;
      final chatId = await chatService.createMeetChat(meet);
      
      if (chatId == null) {
        throw Exception('Failed to create chat for SafeWalk');
      }
      
      print('SafeWalk created successfully with chat');
      
      if (mounted) {
        Navigator.pop(context, meetId);
      }
    } catch (e) {
      print('Error in _submitForm: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // Modified _logSafeWalkCreation to accept meetData instead of Meet object
  Future<void> _logSafeWalkCreation(String meetId, Map<String, dynamic> meetData) async {
    try {
      await Supabase.instance.client.from('safewalk_logs').insert({
        'meet_id': meetId,
        'route': meetData['location'],
        'start_location': _startLocation,
        'end_location': _endLocation,
        'scheduled_time': meetData['time'],
        'creator_id': meetData['creator_id'],
        'security_notified': _notifySecurity,
        'emergency_enabled': _enableEmergencyAlerts,
        'max_participants': _maxParticipants,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'status': 'scheduled',
      });
    } catch (e) {
      print('Error logging SafeWalk creation: $e');
      // Don't fail the operation if logging fails
    }
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }
}