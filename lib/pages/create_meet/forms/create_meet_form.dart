import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/models/meet_form_data.dart';
import 'package:the_meet_app/models/location_prediction.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/services/database_service.dart';
import 'package:the_meet_app/services/image_upload_service.dart';
import 'package:the_meet_app/services/map_service.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/utils/snackbar_util.dart';
import 'package:the_meet_app/models/location_prediction_list.dart';
import 'package:the_meet_app/widgets/create_meet_form_widgets/location_picker_field.dart';
import 'package:the_meet_app/widgets/create_meet_form_widgets/meet_image_picker.dart';
import 'package:the_meet_app/widgets/create_meet_form_widgets/meet_submit_button.dart';

const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
);

class CreateMeetForm extends StatefulWidget {
  final String meetType;

  const CreateMeetForm({super.key, required this.meetType});

  @override
  State<CreateMeetForm> createState() => _CreateMeetFormState();
}

class _CreateMeetFormState extends State<CreateMeetForm> {
  // Form key and form data
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _formData = MeetFormData();
  
  // Location data
  LocationPredictionList _locationPredictions = const LocationPredictionList([]);
  bool _isLoadingPredictions = false;
  bool _isGettingCurrentLocation = false;

  // Service instances
  late DatabaseService _databaseService;
  late MapService _mapService;
  late ImageUploadService _imageUploadService;
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isSubmitting = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _databaseService = databaseService;
    _mapService = MapService();
    _imageUploadService = ImageUploadService();
  }
  
  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  // Helper method to get color for meet type
  Color _getMeetTypeColor() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;
    final primaryColor = customTheme?.colorCategories['Primary Colors']?['Primary Color'];
    final accentColor = customTheme?.colorCategories['Primary Colors']?['Accent Color'];
    
    // Use type-specific colors or theme colors
    switch (widget.meetType.toLowerCase()) {
      case 'study':
      case 'academic':
      case 'study group':
      case 'research discussion':
      case 'tutoring session':
      case 'project collaboration':
      case 'book club':
      case 'academic networking':
        return Colors.blue;
        
      case 'social':
      case 'coffee chat':
      case 'new friend meetup':
      case 'game night':
      case 'networking':
      case 'language exchange':
        return primaryColor ?? Colors.purple;
        
      case 'food':
      case 'meal sharing':
      case 'coffee/drinks':
      case 'restaurant exploration':
      case 'potluck':
      case 'food tasting':
        return Colors.orange;
        
      case 'wellness':
      case 'group workout':
      case 'hiking/walking':
      case 'sports activity':
      case 'meditation session':
      case 'yoga/pilates':
        return Colors.green;
        
      case 'event':
      case 'concert/performance':
      case 'sporting event':
      case 'campus event':
      case 'party/celebration':
      case 'cultural event':
      case 'workshop/seminar':
        return Colors.amber;
        
      case 'safewalk':
      case 'evening walk':
      case 'late night return':
      case 'campus escort':
      case 'group walk':
        return customTheme?.colorCategories['Status Colors']?['Error'] ?? Colors.red;
        
      case 'custom':
      case 'custom (specify)':
        return accentColor ?? Colors.teal;
        
      default:
        return primaryColor ?? const Color(0xFF667eea);
    }
  }

  IconData _getMeetTypeIcon() {
    switch (widget.meetType.toLowerCase()) {
      case 'coffee': return Icons.coffee;
      case 'study': return Icons.school;
      case 'meal': return Icons.restaurant;
      case 'activity': return Icons.sports;
      case 'custom': return Icons.create;
      default: return Icons.group;
    }
  }

  // Image handling
  Future<void> _pickImage() async {
    try {
      final imageFile = await _imageUploadService.pickAndCompressImage();
      setState(() => _formData.coverImageFile = imageFile);
    } catch (e) {
      setState(() => _formData.uploadError = e.toString());
    }
  }

  Future<String?> _uploadCoverImage(String meetId) async {
    if (_formData.coverImageFile == null) return null;
    
    try {
      print('Starting image upload for meet: $meetId');
      print('Image file path: ${_formData.coverImageFile!.path}');
      setState(() => _isUploadingImage = true);
      
      final imageUrl = await _imageUploadService.uploadMeetCoverImage(meetId, _formData.coverImageFile!);
      if (imageUrl == null) {
        print('Image upload failed: null URL returned from service');
        throw Exception('Failed to upload image');
      }
      print('Image uploaded successfully: $imageUrl');
      return imageUrl;
    } catch (e) {
      print('Error during image upload: $e');
      setState(() => _formData.uploadError = e.toString());
      return null;
    } finally {
      setState(() => _isUploadingImage = false);
      print('Image upload process finished');
    }
  }

  // Location handling
  Future<void> _getLocationPredictions(String input) async {
    if (input.isEmpty) return;
    
    setState(() => _isLoadingPredictions = true);
    
    try {
      final predictions = await _mapService.getLocationPredictions(input);
      setState(() => _locationPredictions = predictions);
    } catch (e) {
      print('Error getting predictions: $e');
    } finally {
      setState(() => _isLoadingPredictions = false);
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingCurrentLocation = true);
    
    try {
      final location = await _mapService.getCurrentLocation();
      setState(() {
        _locationController.text = location['address'];
        _formData.location = location['address'];
        _formData.latitude = location['latitude'];
        _formData.longitude = location['longitude'];
      });
    } catch (e) {
      print('Error getting location: $e');
    } finally {
      setState(() => _isGettingCurrentLocation = false);
    }
  }

  // Get coordinates for a selected location prediction
  Future<void> _getLocationCoordinates(LocationPrediction prediction) async {
    try {
      final coordinates = await _mapService.getPlaceCoordinates(prediction.placeId);
      setState(() {
        _formData.latitude = coordinates['latitude'];
        _formData.longitude = coordinates['longitude'];
      });
    } catch (e) {
      print('Error getting coordinates for selected location: $e');
      // Keep default coordinates (0.0, 0.0) if coordinates can't be retrieved
    }
  }

  // Build methods
  Widget _buildHeader() {
    final typeColor = _getMeetTypeColor();
    final typeIcon = _getMeetTypeIcon();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: typeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: typeColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(typeIcon, color: typeColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Creating ${widget.meetType} Meet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: typeColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fill in the details below',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;
    final scaffoldBackground = customTheme?.colorCategories['Background Colors']?['Scaffold Background'] 
        ?? Colors.grey.shade50;
    
    // Get type-specific color
    final typeColor = _getMeetTypeColor();
    
    // Create type-specific gradient
    final typeGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        typeColor,
        typeColor.withOpacity(0.7),
      ],
    );
        
    return Scaffold(
      backgroundColor: scaffoldBackground,
      body: Container(
        decoration: BoxDecoration(gradient: typeGradient),
        child: Column(
          children: [
            // App Bar
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 32.0),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 16),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text(
                      'Create Meet',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Form Content
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, MediaQuery.of(context).padding.bottom + 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 24),
                        
                        MeetImagePicker(
                          imageFile: _formData.coverImageFile,
                          uploadError: _formData.uploadError,
                          onPickImage: _pickImage,
                          onRemoveImage: () => setState(() => _formData.coverImageFile = null),
                        ),
                        const SizedBox(height: 16),
                        
                        // Title Field
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Title',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _getMeetTypeColor(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              decoration: InputDecoration(
                                hintText: 'Give your meet a name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _getMeetTypeColor()),
                                ),
                                prefixIcon: Icon(Icons.title, color: _getMeetTypeColor()),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                              ),
                              validator: (value) => value?.trim().isEmpty == true
                                  ? 'Please enter a title'
                                  : null,
                              onChanged: (value) => setState(() => _formData.title = value),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        // Description Field
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Description',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _getMeetTypeColor(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              decoration: InputDecoration(
                                hintText: 'Add some details about your meet',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _getMeetTypeColor()),
                                ),
                                prefixIcon: Icon(Icons.description, color: _getMeetTypeColor()),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                              ),
                              maxLines: 3,
                              validator: (value) => value?.trim().isEmpty == true
                                  ? 'Please enter a description'
                                  : null,
                              onChanged: (value) => setState(() => _formData.description = value),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        // Location Section
                        Text(
                          'Location',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: _getMeetTypeColor(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: LocationPickerField(
                            controller: _locationController,
                            predictions: _locationPredictions,
                            isLoading: _isLoadingPredictions,
                            onChanged: (value) {
                              _getLocationPredictions(value);
                              // Update form data with typed location and default coordinates
                              setState(() {
                                _formData.location = value;
                                // Set default coordinates for custom locations
                                // These will be overridden if user selects from predictions
                                if (value.isNotEmpty) {
                                  _formData.latitude = 0.0;
                                  _formData.longitude = 0.0;
                                }
                              });
                            },
                            onLocationSelected: (prediction) async {
                              setState(() {
                                _locationController.text = prediction.description;
                                _formData.location = prediction.description;
                                _locationPredictions = const LocationPredictionList([]);
                              });
                              
                              // Get coordinates for the selected prediction
                              await _getLocationCoordinates(prediction);
                            },
                            onGetCurrentLocation: _getCurrentLocation,
                            isGettingCurrentLocation: _isGettingCurrentLocation,
                            accentColor: _getMeetTypeColor(),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Date & Time Section
                        Text(
                          'Date & Time',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: _getMeetTypeColor(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                title: const Text('Date'),
                                subtitle: Text(
                                  '${_formData.meetDate.day}/${_formData.meetDate.month}/${_formData.meetDate.year}',
                                ),
                                trailing: Icon(Icons.calendar_today, color: _getMeetTypeColor()),
                                onTap: () async {
                                  final pickedDate = await showDatePicker(
                                    context: context,
                                    initialDate: _formData.meetDate,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (pickedDate != null) {
                                    setState(() => _formData.meetDate = pickedDate);
                                  }
                                },
                              ),
                              const Divider(height: 1),
                              ListTile(
                                title: const Text('Time'),
                                subtitle: Text(_formData.meetTime.format(context)),
                                trailing: Icon(Icons.access_time, color: _getMeetTypeColor()),
                                onTap: () async {
                                  final pickedTime = await showTimePicker(
                                    context: context,
                                    initialTime: _formData.meetTime,
                                  );
                                  if (pickedTime != null) {
                                    setState(() => _formData.meetTime = pickedTime);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Group Size Section
                        Text(
                          'Group Size',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: _getMeetTypeColor(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.group, color: _getMeetTypeColor()),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Maximum Participants',
                                    style: TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                              Slider(
                                value: _formData.maxParticipants.toDouble(),
                                min: 2,
                                max: 20,
                                divisions: 18,
                                activeColor: _getMeetTypeColor(),
                                label: _formData.maxParticipants.toString(),
                                onChanged: (value) {
                                  setState(() {
                                    _formData.maxParticipants = value.round();
                                  });
                                },
                              ),
                              Center(
                                child: Text(
                                  _formData.maxParticipants >= 20 
                                      ? 'No limit'
                                      : '${_formData.maxParticipants} people',
                                  style: TextStyle(
                                    color: _getMeetTypeColor(),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        
                        // Submit Button
                        MeetSubmitButton(
                          isSubmitting: _isSubmitting,
                          isUploadingImage: _isUploadingImage,
                          onSubmit: _submitForm,
                          meetType: widget.meetType,
                        ),
                      ],
                    ),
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
    if (!_formKey.currentState!.validate() || !_formData.isValid()) {
      print('Form validation failed');
      return;
    }
    
    setState(() => _isSubmitting = true);
    print('Starting meet creation process...');
    
    try {
      // Check if user is authenticated with Supabase
      final supabaseUser = _supabase.auth.currentUser;
      if (supabaseUser == null) {
        print('Authentication failed: No user logged in');
        throw Exception('Please sign in to create a meet');
      }
      print('User authenticated: ${supabaseUser.id}');

      // Upload cover image first if provided
      String? imageUrl;
      if (_formData.coverImageFile != null) {
        print('Starting image upload process...');
        // Generate a temporary ID for the image
        final tempId = DateTime.now().millisecondsSinceEpoch.toString();
        imageUrl = await _uploadCoverImage(tempId);
        if (imageUrl == null) {
          print('Image upload failed: No URL returned');
          throw Exception('Failed to upload image. Please try again.');
        }
        print('Image uploaded successfully: $imageUrl');
      } else {
        print('No image to upload');
      }

      print('Creating meet in database...');
      // Create a Meet object
      final location = _formData.toLocationMap();
      final meet = Meet.create(
        type: widget.meetType,
        title: _formData.title,
        description: _formData.description,
        time: _formData.meetDateTime,
        location: location['address'] ?? '',
        latitude: (location['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (location['longitude'] as num?)?.toDouble() ?? 0.0,
        maxParticipants: _formData.maxParticipants,
        creatorId: supabaseUser.id,
        imageUrl: imageUrl,
      );
      
      // Create the meet in the database
      final meetId = await _databaseService.createMeet(meet);
      
      if (meetId == null) {
        print('Meet creation failed: No meetId returned');
        throw Exception('Failed to create meet. Please try again.');
      }
      print('Meet created successfully with ID: $meetId');
      
      // Create chat for the meet if enabled
      if (_formData.isChatEnabled) {
        try {
          print('Creating chat for meet...');
          final createdMeet = await _databaseService.getMeetById(meetId);
          if (createdMeet != null) {
            final chatId = await chatService.createMeetChat(createdMeet);
            if (chatId != null) {
              await _supabase
                  .from('meets')
                  .update({'chat_id': chatId})
                  .eq('id', meetId);
              print('Chat created successfully with ID: $chatId');
            } else {
              print('Chat creation failed: No chatId returned');
            }
          } else {
            print('Chat creation failed: Could not fetch meet details');
          }
        } catch (e) {
          print('Error creating chat: $e');
          // Don't fail the entire operation if chat creation fails
        }
      } else {
        print('Chat creation skipped: Chat not enabled');
      }
      
      // Show success message and navigate back
      if (mounted) {
        print('Meet creation completed, showing success message');
        SnackBarUtil.showSuccess(
          context,
          '${widget.meetType} meet created successfully!'
        );
        // Navigate back to home tab to refresh the meet list
        Navigator.pushNamedAndRemoveUntil(
          context, 
          '/home', 
          (route) => false,
          arguments: 0, // Home tab index
        );
      }
    } catch (e) {
      print('Error during meet creation: $e');
      if (mounted) {
        SnackBarUtil.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
        print('Meet creation process finished');
      }
    }
  }
}
