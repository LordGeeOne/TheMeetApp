import 'package:flutter/material.dart';
import '../services/supabase_test.dart';

class SupabaseTestScreen extends StatefulWidget {
  @override
  _SupabaseTestScreenState createState() => _SupabaseTestScreenState();
}

class _SupabaseTestScreenState extends State<SupabaseTestScreen> {
  bool _isRunning = false;
  List<String> _logs = [];

  void _runTests() async {
    setState(() {
      _isRunning = true;
      _logs.clear();
    });

    try {
      await SupabaseTest.runAllTests();
      setState(() {
        _logs.add('Tests completed! Check the console for detailed output.');
      });
    } catch (e) {
      setState(() {
        _logs.add('Error running tests: $e');
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Supabase Tests'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: _isRunning ? null : _runTests,
              child: Text(_isRunning ? 'Running Tests...' : 'Run Supabase Tests'),
            ),
            SizedBox(height: 20),
            Expanded(
              child: Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _logs.map((log) => Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        log,
                        style: TextStyle(
                          color: log.contains('✅') ? Colors.green : 
                                 log.contains('❌') ? Colors.red : Colors.white,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    )).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
