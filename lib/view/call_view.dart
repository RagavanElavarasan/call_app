import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../controller/call_controller.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';

class CallView extends StatefulWidget {
  final String channelName;
  final int uid;
  final bool isVideoCall;
  final String token;
  const CallView({
    required this.channelName,
    required this.uid,
    this.token = '',
    this.isVideoCall = true,
    Key? key,
  }) : super(key: key);

  @override
  State<CallView> createState() => _CallViewState();
}

class _CallViewState extends State<CallView> {
  final CallController _controller = CallController();
  bool _initialized = false;
  String _debugInfo = '';
  bool _muted = false;
  bool _cameraOff = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerUpdate);
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _debugInfo = 'Requesting permissions...';
    });
    final statuses = await [
      Permission.microphone,
      if (widget.isVideoCall) Permission.camera,
    ].request();
    setState(() {
      _debugInfo += '\nPermissions: ' + statuses.toString();
      _debugInfo += '\nInitializing Agora...';
    });
    await _controller.initialize(isVideoCall: widget.isVideoCall);
    setState(() {
      _debugInfo += '\nJoining channel: ' + widget.channelName;
    });
    await _controller.joinChannel(widget.channelName, widget.uid, token: widget.token);
    setState(() {
      _initialized = true;
      _debugInfo += '\nInitialization complete.';
    });
  }

  @override
  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    _controller.leaveChannel();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 24),
              Text(_debugInfo),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isVideoCall ? 'Video Call' : 'Audio Call'),
      ),
      body: Stack(
        children: [
          if (widget.isVideoCall)
            Positioned.fill(
              child: AgoraVideoView(
                controller: VideoViewController(
                  rtcEngine: _controller.engine,
                  canvas: const VideoCanvas(uid: 0),
                  useAndroidSurfaceView: true,
                ),
              ),
            ),
          // Remote participants as small thumbnails
          Positioned(
            right: 8,
            top: 8,
            child: Column(
              children: _controller.remoteUids.map(
                (uid) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  width: 120,
                  height: 160,
                  color: Colors.black,
                  child: AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: _controller.engine,
                      canvas: VideoCanvas(uid: uid),
                      connection: RtcConnection(channelId: widget.channelName),
                      useAndroidSurfaceView: true,
                    ),
                  ),
                ),
              ).toList(),
            ),
          ),
          Positioned(
            left: 8,
            bottom: 8,
            right: 8,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 200),
              color: Colors.black.withOpacity(0.5),
              padding: const EdgeInsets.all(8),
              child: SingleChildScrollView(
                child: Text(
                  _debugInfo + '\n' + _controller.logs.join('\n'),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(8),
              color: Colors.black.withOpacity(0.5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Participants: ' +
                        ([if (_controller.localUid != null) _controller.localUid!] + _controller.remoteUids)
                            .map((e) => e.toString())
                            .join(', '),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: Icon(_muted ? Icons.mic_off : Icons.mic),
                onPressed: () async {
                  setState(() => _muted = !_muted);
                  await _controller.engine.muteLocalAudioStream(_muted);
                },
              ),
              if (widget.isVideoCall)
                IconButton(
                  icon: Icon(_cameraOff ? Icons.videocam_off : Icons.videocam),
                  onPressed: () async {
                    setState(() => _cameraOff = !_cameraOff);
                    if (_cameraOff) {
                      await _controller.engine.disableVideo();
                    } else {
                      await _controller.engine.enableVideo();
                    }
                  },
                ),
              if (widget.isVideoCall)
                IconButton(
                  icon: const Icon(Icons.cameraswitch),
                  onPressed: () async {
                    await _controller.engine.switchCamera();
                  },
                ),
              FloatingActionButton(
                backgroundColor: Colors.red,
                onPressed: () => Navigator.pop(context),
                child: const Icon(Icons.call_end),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
