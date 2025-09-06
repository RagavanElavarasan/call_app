import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import '../agora_config.dart';

typedef VoidCallback = void Function();

class CallController {
  late RtcEngine _engine;
  bool _initialized = false;
  final List<int> remoteUids = [];
  final List<VoidCallback> _listeners = [];
  bool _isVideoCall = true;
  final List<String> logs = [];
  int? localUid;

  Future<void> initialize({bool isVideoCall = true}) async {
    _engine = createAgoraRtcEngine();
    await _engine.initialize(RtcEngineContext(appId: agoraAppId));
    _isVideoCall = isVideoCall;
    // Explicit media setup
    await _engine.setChannelProfile(ChannelProfileType.channelProfileCommunication);
    await _engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
    await _engine.enableAudio();
    if (_isVideoCall) {
      await _engine.enableVideo();
    } else {
      await _engine.disableVideo();
    }
    _engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          localUid = connection.localUid;
          _log('onJoinChannelSuccess: channel=' + (connection.channelId ?? '') + ', uid=' + connection.localUid.toString());
          _notify();
        },
        onConnectionStateChanged: (connection, state, reason) {
          _log('onConnectionStateChanged: state=' + state.toString() + ', reason=' + reason.toString());
        },
        onError: (err, msg) {
          _log('onError: ' + err.toString() + ', ' + msg);
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          _log('onUserJoined: uid=' + remoteUid.toString());
          remoteUids.add(remoteUid);
          _notify();
        },
        onUserOffline: (connection, remoteUid, reason) {
          _log('onUserOffline: uid=' + remoteUid.toString() + ', reason=' + reason.toString());
          remoteUids.remove(remoteUid);
          _notify();
        },
        onRemoteVideoStateChanged: (connection, remoteUid, state, reason, elapsed) {
          _log('onRemoteVideoStateChanged: uid=' + remoteUid.toString() + ', state=' + state.toString() + ', reason=' + reason.toString());
        },
        onLocalVideoStateChanged: (source, state, error) {
          _log('onLocalVideoStateChanged: state=' + state.toString() + ', error=' + error.toString());
        },
      ),
    );
    if (_isVideoCall) {
      // Start local preview so the local camera can render immediately
      await _engine.startPreview();
    }
    _initialized = true;
  }

  Future<void> joinChannel(String channelName, int uid, {String token = ''}) async {
    if (!_initialized) {
      throw Exception('RtcEngine not initialized. Call initialize() first.');
    }
    _log('joinChannel: channel=' + channelName + ', uid=' + uid.toString());
    await _engine.joinChannel(
      token: token,
      channelId: channelName,
      uid: uid,
      options: ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        publishCameraTrack: _isVideoCall,
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
        autoSubscribeVideo: true,
      ),
    );
  }

  Future<void> leaveChannel() async {
    if (!_initialized) {
      throw Exception('RtcEngine not initialized. Call initialize() first.');
    }
    await _engine.leaveChannel();
    remoteUids.clear();
    _notify();
    _log('leaveChannel');
  }

  RtcEngine get engine {
    if (!_initialized) {
      throw Exception('RtcEngine not initialized. Call initialize() first.');
    }
    return _engine;
  }

  void addListener(VoidCallback listener) => _listeners.add(listener);
  void removeListener(VoidCallback listener) => _listeners.remove(listener);
  void _notify() {
    for (final l in List<VoidCallback>.from(_listeners)) {
      l();
    }
  }

  void _log(String message) {
    logs.add(message);
    if (logs.length > 200) {
      logs.removeAt(0);
    }
    _notify();
  }
}
