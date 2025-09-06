import 'package:flutter/material.dart';
import 'call_view.dart';

class HomeView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Agora Calls'),
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: AgoraCallForm(),
          ),
        ],
      ),
    );
  }
}

class AgoraCallForm extends StatefulWidget {
  @override
  State<AgoraCallForm> createState() => _AgoraCallFormState();
}

class _AgoraCallFormState extends State<AgoraCallForm> {
  final TextEditingController _channelController = TextEditingController();
  final TextEditingController _uidController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  bool _isVideoCall = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _channelController,
          decoration: const InputDecoration(labelText: 'Channel Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _uidController,
          decoration: const InputDecoration(labelText: 'Your UID (number)'),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tokenController,
          decoration: const InputDecoration(labelText: 'Token (optional for testing)'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Call Type:'),
            Radio<bool>(
              value: true,
              groupValue: _isVideoCall,
              onChanged: (val) => setState(() => _isVideoCall = val!),
            ),
            const Text('Video'),
            Radio<bool>(
              value: false,
              groupValue: _isVideoCall,
              onChanged: (val) => setState(() => _isVideoCall = val!),
            ),
            const Text('Audio'),
          ],
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            final channel = _channelController.text.trim();
            final uid = int.tryParse(_uidController.text.trim()) ?? 0;
            final token = _tokenController.text.trim();
            if (channel.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CallView(
                    channelName: channel,
                    uid: uid,
                    token: token,
                    isVideoCall: _isVideoCall,
                  ),
                ),
              );
            }
          },
          child: const Text('Join Call'),
        ),
      ],
    );
  }
}
