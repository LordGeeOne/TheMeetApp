import 'package:flutter/material.dart';
import 'meet_templates_page.dart';
// Add this import
import '../../main.dart'; // Import to access the global databaseService

class CreateMeetForm extends StatefulWidget {
  final MeetTemplate template;

  const CreateMeetForm({super.key, required this.template});

  @override
  State<CreateMeetForm> createState() => _CreateMeetFormState();
}

class _CreateMeetFormState extends State<CreateMeetForm> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';
  String _description = '';
  String _location = '';
  String _destination = '';
  bool _isReturnWalk = false; // New field for return walks
  int _maxParticipants = 5;
  
  // Requirements selection
  bool _hasDressCode = false;
  bool _hasAgeGroup = false;
  bool _hasGenderRestriction = false;  // New field for gender restriction
  String _dressCode = 'Casual';
  String _customDressCode = ''; // For custom dress code input
  String _ageGroup = '18+'; // Default to 18+
  String _genderRestriction = 'All Genders';  // Default to All Genders
  bool _isChatEnabled = true;
  
  // Time defaults - current date and 30 minutes from now
  DateTime _meetDate = DateTime.now();
  late TimeOfDay _meetTime;
  
  final List<String> _dressCodeOptions = [
    'Casual', 'Business Casual', 'Formal', 'Sports/Athletic', 'Custom'
  ];
  
  // Age group options - now starting at 18+ for safety and legal reasons
  final List<String> _ageGroupOptions = [
    '18+', '21+', '30+', '40+', '50+'
  ];

  // Gender options
  final List<String> _genderOptions = [
    'All Genders', 'Women Only', 'Men Only', 'Non-binary Only'
  ];

  // SPU specific locations
  final List<String> _spuLocations = [
    'Central Campus',
    'South Campus',
    'Rise Residence',
    'Scanlan McGregor Residence',
    'North Campus',
    'Templar Residence',
    'Madeira Residence',
    'My Student SA',
    'Scanlan 8-9',
    'Rathaga Residence',
    'Mhudi Residence'
  ];
  
  String _startLocation = 'Central Campus';
  String _endLocation = 'Rise Residence';

  // Repeat options
  bool _isRepeating = false;
  String _repeatInterval = 'Daily'; // Changed default to Daily
  
  // Define repeat options with availability
  final List<Map<String, dynamic>> _repeatOptions = [
    {'value': 'Daily', 'enabled': true},
    {'value': 'Weekly', 'enabled': false},
    {'value': 'Monthly', 'enabled': false},
  ];

  // Add loading state
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Initialize time to 30 minutes from now
    final now = DateTime.now();
    _meetTime = TimeOfDay(
      hour: (now.hour + ((now.minute + 30) ~/ 60)) % 24,
      minute: (now.minute + 30) % 60
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template.type == MeetType.spuSafeWalk 
            ? 'Request Safe Walk' 
            : 'Create ${widget.template.title}'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SPU Safe Walk specific UI
              if (widget.template.type == MeetType.spuSafeWalk) ...[
                Container(
                  padding: const EdgeInsets.all(16.0),
                  color: const Color(0xFF2A2A2A), // Darker background
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info, color: Color(0xFFFF8C00)), // Orange icon
                          SizedBox(width: 8.0),
                          Expanded(
                            child: Text(
                              'This service is exclusively for SPU students',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white, // White text for dark background
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.0),
                      Text(
                        'Security personnel will be notified and can track your walk for safety purposes. Chat will be enabled to communicate with security.',
                        style: TextStyle(color: Colors.white70), // Light gray text
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Location Section for SPU Safe Walk
                _buildSectionHeader('Location Details'),
                const Text(
                  'Note: Locations in proximity are grouped together for easier selection.',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Starting Location *',
                    hintText: 'Where are you now?',
                  ),
                  value: _startLocation,
                  items: _spuLocations.map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _startLocation = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Destination *',
                    hintText: 'Where are you going?',
                  ),
                  value: _endLocation,
                  items: _spuLocations.map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _endLocation = value;
                      });
                    }
                  },
                ),
                
                // Date and Time Section
                _buildSectionHeader('Date & Time'),
                ListTile(
                  title: const Text('Date'),
                  subtitle: Text(
                    '${_meetDate.day}/${_meetDate.month}/${_meetDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: _meetDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _meetDate = pickedDate;
                      });
                    }
                  },
                ),
                ListTile(
                  title: const Text('Time'),
                  subtitle: Text(_meetTime.format(context)),
                  trailing: const Icon(Icons.access_time),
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
                
                // Note about chat being always enabled
                _buildSectionHeader('Additional Information'),
                const ListTile(
                  leading: Icon(Icons.chat, color: Colors.green),
                  title: Text('Chat is enabled'),
                  subtitle: Text('You can communicate with security during your walk'),
                ),
                
                const SizedBox(height: 32),
              ] else ...[
                // Basic Details Section for non-SPU templates
                _buildSectionHeader('Basic Details'),
                
                // Only show title field for non-Walk/Travel meets
                if (widget.template.type != MeetType.walkTravel) ...[
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Meet Title *',
                      hintText: 'Enter a descriptive title',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a title';
                      }
                      return null;
                    },
                    onChanged: (value) => _title = value,
                  ),
                  const SizedBox(height: 16),
                ],
                
                // Description field - now optional
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'What will you do during this meet? (optional)',
                  ),
                  maxLines: 3,
                  onChanged: (value) => _description = value,
                ),
                const SizedBox(height: 16),
                
                // Location Section for non-SPU templates
                _buildSectionHeader('Location Details'),
                if (widget.template.type == MeetType.walkTravel) ...[
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Starting Location *',
                      hintText: 'Where will you meet initially?',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a starting location';
                      }
                      return null;
                    },
                    onChanged: (value) => _location = value,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Destination *',
                      hintText: 'Where will you end up?',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a destination';
                      }
                      return null;
                    },
                    onChanged: (value) => _destination = value,
                  ),
                  const SizedBox(height: 16),
                  // Return walk option
                  SwitchListTile(
                    title: const Text('Return Walk'),
                    subtitle: const Text('Will the group return to the starting point?'),
                    value: _isReturnWalk,
                    onChanged: (bool value) {
                      setState(() {
                        _isReturnWalk = value;
                      });
                    },
                  ),
                ] else ...[
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Location *',
                      hintText: 'Where will this meet take place?',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a location';
                      }
                      return null;
                    },
                    onChanged: (value) => _location = value,
                  ),
                ],
                const SizedBox(height: 16),
                
                // Date and Time Section with guidance and new repeat options
                _buildSectionHeader('Date & Time'),
                Container(
                  padding: const EdgeInsets.all(12.0),
                  color: const Color(0xFF2A2A2A), // Darker background
                  child: const Text(
                    'Tip: Allow at least 30 minutes for others to join your meet!',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontStyle: FontStyle.italic,
                      color: Colors.white70, // Light gray text
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Date'),
                  subtitle: Text(
                    '${_meetDate.day}/${_meetDate.month}/${_meetDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: _meetDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _meetDate = pickedDate;
                      });
                    }
                  },
                ),
                ListTile(
                  title: const Text('Time'),
                  subtitle: Text(_meetTime.format(context)),
                  trailing: const Icon(Icons.access_time),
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
                
                // New repeat option
                SwitchListTile(
                  title: const Text('Repeat Meet'),
                  subtitle: Text(_isRepeating 
                      ? 'This meet will repeat $_repeatInterval' 
                      : 'This is a one-time meet'),
                  value: _isRepeating,
                  onChanged: (bool value) {
                    setState(() {
                      _isRepeating = value;
                    });
                  },
                ),
                
                // Show interval selection if repeating is enabled
                if (_isRepeating) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0),
                    child: Row(
                      children: [
                        const Text('Repeat: '),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            value: _repeatInterval,
                            items: _repeatOptions.map<DropdownMenuItem<String>>((Map<String, dynamic> option) {
                              return DropdownMenuItem<String>(
                                value: option['value'],
                                enabled: option['enabled'],
                                child: Text(
                                  option['value'],
                                  style: !option['enabled'] 
                                      ? const TextStyle(color: Colors.grey)
                                      : null,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _repeatInterval = value;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Add a note about only daily repeats being available
                  const Padding(
                    padding: EdgeInsets.only(left: 16.0, top: 8.0),
                    child: Text(
                      'Note: Currently only daily repeats are available.',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontStyle: FontStyle.italic,
                        color: Colors.white60, // Update to a lighter gray for better contrast
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                
                // Participation Section with clarification
                _buildSectionHeader('Participation'),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: const Text(
                    'The count includes you as the organizer.',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text('Maximum Participants: $_maxParticipants'),
                    ),
                    Slider(
                      value: _maxParticipants.toDouble(),
                      min: 2,
                      max: 50,
                      divisions: 48,
                      label: _maxParticipants.toString(),
                      onChanged: (value) {
                        setState(() {
                          _maxParticipants = value.round();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Requirements Section as optional bubbles
                _buildSectionHeader('Requirements (Optional)'),
                Container(
                  padding: const EdgeInsets.all(12.0),
                  color: const Color(0xFF2A2A2A), // Darker background
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFFFF8C00)), // Orange icon
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'For safety and legal reasons, all meets require participants to be 18+',
                          style: TextStyle(fontSize: 13.0, color: Colors.white70), // Light gray text
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8.0,
                  children: [
                    FilterChip(
                      label: const Text('Dress Code'),
                      selected: _hasDressCode,
                      onSelected: (selected) {
                        setState(() {
                          _hasDressCode = selected;
                        });
                      },
                      avatar: Icon(_hasDressCode ? Icons.check_circle : null),
                      backgroundColor: Colors.grey[200],
                      selectedColor: Colors.blue[100],
                    ),
                    FilterChip(
                      label: const Text('Age Restriction'),
                      selected: _hasAgeGroup,
                      onSelected: (selected) {
                        setState(() {
                          _hasAgeGroup = selected;
                        });
                      },
                      avatar: Icon(_hasAgeGroup ? Icons.check_circle : null),
                      backgroundColor: Colors.grey[200],
                      selectedColor: Colors.blue[100],
                    ),
                    FilterChip(
                      label: const Text('Gender'),
                      selected: _hasGenderRestriction,
                      onSelected: (selected) {
                        setState(() {
                          _hasGenderRestriction = selected;
                        });
                      },
                      avatar: Icon(_hasGenderRestriction ? Icons.check_circle : null),
                      backgroundColor: Colors.grey[200],
                      selectedColor: Colors.blue[100],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Dress Code (only shown if selected)
                if (_hasDressCode) ...[
                  const Text(
                    'Dress Code',
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Select Dress Code',
                    ),
                    value: _dressCode,
                    items: _dressCodeOptions.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _dressCode = value;
                        });
                      }
                    },
                  ),
                  // Show text field for custom dress code
                  if (_dressCode == 'Custom') ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Custom Dress Code',
                        hintText: 'Describe your preferred dress code',
                      ),
                      onChanged: (value) => _customDressCode = value,
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
                
                // Age Group (only shown if selected) - updated label
                if (_hasAgeGroup) ...[
                  const Text(
                    'Age Restriction',
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'All participants must be 18+. You can set a higher age restriction if needed.',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontStyle: FontStyle.italic,
                      color: Colors.white60, // Slightly dimmer text
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Minimum Age Requirement',
                    ),
                    value: _ageGroup,
                    items: _ageGroupOptions.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _ageGroup = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Gender Restriction (only shown if selected)
                if (_hasGenderRestriction) ...[
                  const Text(
                    'Gender',
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    color: const Color(0xFF2A2A2A), // Darker background
                    child: const Row(
                      children: [
                        Icon(Icons.people, color: Color(0xFFFF8C00)), // Orange icon
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'We encourage inclusive meets. Consider whether a gender restriction is necessary.',
                            style: TextStyle(fontSize: 13.0, color: Colors.white70), // Light gray text
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Gender Preference',
                    ),
                    value: _genderRestriction,
                    items: _genderOptions.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _genderRestriction = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                
                // Communication Section
                _buildSectionHeader('Communication'),
                SwitchListTile(
                  title: const Text('Enable Chat'),
                  subtitle: const Text('Allow participants to chat before the meet'),
                  value: _isChatEnabled,
                  onChanged: (bool value) {
                    setState(() {
                      _isChatEnabled = value;
                    });
                  },
                ),
                const SizedBox(height: 32),
              ],
              
              // Submit Button
              Center(
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(200, 50),
                    backgroundColor: widget.template.type == MeetType.spuSafeWalk
                        ? Colors.blue[700]
                        : null,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.0),
                        )
                      : Text(
                          widget.template.type == MeetType.spuSafeWalk
                              ? 'Request Safe Walk'
                              : 'Create Meet'
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Extract submit form logic to a separate method
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSubmitting = true;
    });
    
    try {
      // Auto-generate titles for certain templates
      if (widget.template.type == MeetType.spuSafeWalk) {
        _title = 'Walk from $_startLocation to $_endLocation';
        _description = 'SPU Safe Walk security escort';
        _isChatEnabled = true; // Always enabled for SPU
      } else if (widget.template.type == MeetType.walkTravel) {
        _title = _isReturnWalk 
            ? 'Walk from $_location to $_destination and back' 
            : 'Walk from $_location to $_destination';
      }
      
      // Process custom dress code
      if (_hasDressCode && _dressCode == 'Custom') {
        _dressCode = _customDressCode;
      }

      // Reset gender restriction if not needed
      if (!_hasGenderRestriction) {
        _genderRestriction = 'All Genders';
      }

      // Update description with repeat info if needed
      if (_isRepeating && widget.template.type != MeetType.spuSafeWalk) {
        String repeatingInfo = 'Repeats $_repeatInterval';
        _description = _description.isEmpty 
            ? repeatingInfo 
            : '$_description\n$repeatingInfo';
      }
      
      // Create location map
      Map<String, dynamic> locationMap;
      if (widget.template.type == MeetType.spuSafeWalk) {
        locationMap = {
          'startLocation': _startLocation,
          'endLocation': _endLocation,
          'address': 'From $_startLocation to $_endLocation'
        };
      } else if (widget.template.type == MeetType.walkTravel) {
        locationMap = {
          'startLocation': _location,
          'endLocation': _destination,
          'isReturnWalk': _isReturnWalk,
          'address': 'From $_location to $_destination${_isReturnWalk ? ' and back' : ''}'
        };
      } else {
        locationMap = {
          'address': _location
        };
      }
      
      // Create requirements map
      final Map<String, dynamic> requirements = {};
      if (_hasDressCode) {
        requirements['dressCode'] = _dressCode;
      }
      if (_hasAgeGroup) {
        requirements['ageGroup'] = _ageGroup;
      }
      if (_hasGenderRestriction) {
        requirements['gender'] = _genderRestriction;
      }
      
      // Additional details
      final Map<String, dynamic> additionalDetails = {
        'chatEnabled': _isChatEnabled,
        'isRepeating': _isRepeating,
        'repeatInterval': _isRepeating ? _repeatInterval : null,
      };
      
      // Build the meet datetime
      final meetDateTime = DateTime(
        _meetDate.year,
        _meetDate.month,
        _meetDate.day,
        _meetTime.hour,
        _meetTime.minute,
      );
      
      // Call the database service to create the meet
      final meetId = await databaseService.createMeet(
        type: widget.template.type.toString().split('.').last, // Convert enum to string
        title: _title,
        description: _description,
        meetTime: meetDateTime,
        location: locationMap,
        maxParticipants: _maxParticipants,
        requirements: requirements,
        additionalDetails: additionalDetails,
      );
      
      print('Meet created with ID: $meetId');
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.template.type == MeetType.spuSafeWalk
                ? 'Safe Walk request submitted. Security has been notified.'
                : 'Meet created successfully!'
          ),
          backgroundColor: Colors.green,
        ),
      );
      
      // Navigate back
      Navigator.pop(context);
      Navigator.pop(context);
    } catch (e) {
      print('Error creating meet: $e');
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create meet: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
      
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Widget _buildSectionHeader(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
