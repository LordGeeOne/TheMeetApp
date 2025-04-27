import 'package:flutter/material.dart';
import 'create_meet_form.dart';

class CreateMeetPage extends StatefulWidget {
  final String meetType;
  
  const CreateMeetPage({super.key, required this.meetType});

  @override
  State<CreateMeetPage> createState() => _CreateMeetPageState();
}

class _CreateMeetPageState extends State<CreateMeetPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Create ${widget.meetType} Meet'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: CreateMeetForm(meetType: widget.meetType),
      ),
    );
  }
}