import 'package:flutter/material.dart';
import '../../services/database_service.dart';

class CreateMeetForm extends StatefulWidget {
  final String meetType;

  const CreateMeetForm({super.key, required this.meetType});

  @override
  State<CreateMeetForm> createState() => _CreateMeetFormState();
}

class _CreateMeetFormState extends State<CreateMeetForm> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';
  String _description = '';
  String _location = '';
  bool _isReturnWalk = false;
  int _maxParticipants = 5;
  bool _isChatEnabled = true;

  // Time defaults - current date and 30 minutes from now
  DateTime _meetDate = DateTime.now();
  late TimeOfDay _meetTime;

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
    final db = DatabaseService();
    return Scaffold(
      appBar: AppBar(
        title: Text('Create ${widget.meetType} Meet'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Basic Details Section
              _buildSectionHeader('Basic Details'),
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
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What will you do during this meet? (optional)',
                ),
                maxLines: 3,
                onChanged: (value) => _description = value,
              ),
              const SizedBox(height: 16),
              _buildSectionHeader('Location Details'),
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
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
              _buildSectionHeader('Participation'),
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
              const SizedBox(height: 32),
              Center(
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : () => _submitForm(db),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(200, 50),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.0),
                        )
                      : const Text('Create Meet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isSubmitting = false;

  Future<void> _submitForm(DatabaseService db) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });
    try {
      final meetDateTime = DateTime(
        _meetDate.year,
        _meetDate.month,
        _meetDate.day,
        _meetTime.hour,
        _meetTime.minute,
      );
      final locationMap = {'address': _location};
      final requirements = <String, dynamic>{};
      final additionalDetails = <String, dynamic>{};
      final meetId = await db.createMeet(
        type: widget.meetType,
        title: _title,
        description: _description,
        meetTime: meetDateTime,
        location: locationMap,
        maxParticipants: _maxParticipants,
        requirements: requirements,
        additionalDetails: additionalDetails,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Meet created successfully!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context);
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create meet: \\${e.toString()}'), backgroundColor: Colors.red),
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
