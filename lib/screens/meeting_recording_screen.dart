import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class MeetingRecordingScreen extends StatefulWidget {
  final String meetingId;
  final String participantId;
  final String counterpartyName;
  final String? executiveSummary;

  const MeetingRecordingScreen({
    super.key,
    required this.meetingId,
    required this.participantId,
    required this.counterpartyName,
    this.executiveSummary,
  });

  @override
  State<MeetingRecordingScreen> createState() => _MeetingRecordingScreenState();
}

class _MeetingRecordingScreenState extends State<MeetingRecordingScreen> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  
  bool _isRecording = false;
  bool _isInitializing = false;
  bool _isUploading = false;
  bool _uploadSuccess = false;
  String? _error;
  String? _recordingPath;
  
  // Recording stats
  Duration _recordingDuration = Duration.zero;
  Timer? _durationTimer;
  double _audioLevel = 0.0;
  StreamSubscription<Amplitude>? _amplitudeSubscription;

  @override
  void dispose() {
    _durationTimer?.cancel();
    _amplitudeSubscription?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<bool> _requestPermissions() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> _startRecording() async {
    setState(() {
      _isInitializing = true;
      _error = null;
      _uploadSuccess = false;
    });

    try {
      final hasPermission = await _requestPermissions();
      if (!hasPermission) {
        setState(() {
          _error = 'Microphone permission denied';
          _isInitializing = false;
        });
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/meeting_${widget.meetingId}_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );

      _recordingPath = filePath;

      // Start duration timer
      _recordingDuration = Duration.zero;
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() {
          _recordingDuration += const Duration(seconds: 1);
        });
      });

      // Start amplitude monitoring
      _amplitudeSubscription = _audioRecorder.onAmplitudeChanged(
        const Duration(milliseconds: 100),
      ).listen((amplitude) {
        setState(() {
          // Convert dB to 0-100 scale (dB is typically -60 to 0)
          final normalized = ((amplitude.current + 60) / 60).clamp(0.0, 1.0);
          _audioLevel = normalized * 100;
        });
      });

      setState(() {
        _isRecording = true;
        _isInitializing = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to start recording: $e';
        _isInitializing = false;
      });
    }
  }

  Future<void> _stopRecording() async {
    try {
      _durationTimer?.cancel();
      _amplitudeSubscription?.cancel();
      
      final path = await _audioRecorder.stop();
      
      setState(() {
        _isRecording = false;
        _audioLevel = 0;
        _recordingPath = path;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to stop recording: $e';
        _isRecording = false;
      });
    }
  }

  Future<void> _uploadRecording() async {
    if (_recordingPath == null) {
      setState(() => _error = 'No recording to upload');
      return;
    }

    setState(() {
      _isUploading = true;
      _error = null;
    });

    try {
      final file = File(_recordingPath!);
      if (!await file.exists()) {
        throw Exception('Recording file not found');
      }

      final success = await ApiService().uploadMeetingRecording(
        meetingId: widget.meetingId,
        participantId: widget.participantId,
        audioFile: file,
      );

      if (success) {
        setState(() {
          _uploadSuccess = true;
          _isUploading = false;
        });

        // Navigate back after short delay
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        throw Exception('Upload failed');
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to upload: $e';
        _isUploading = false;
      });
    }
  }

  void _clearRecording() {
    setState(() {
      _recordingPath = null;
      _recordingDuration = Duration.zero;
      _uploadSuccess = false;
      _error = null;
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<bool> _onWillPop() async {
    if (_isRecording) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Recording in progress'),
          content: const Text('Are you sure you want to leave? The recording will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.errorRed),
              child: const Text('Leave'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await _stopRecording();
        return true;
      }
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isRecording,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light, // Light status bar icons on dark background
        child: Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
              ),
            ),
            child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  if (widget.executiveSummary != null) _buildExecutiveSummary(),
                  const SizedBox(height: 8),
                  if (_error != null) _buildError(),
                  if (_uploadSuccess) _buildSuccessMessage(),
                  const SizedBox(height: 16),
                  if (_isRecording) _buildAudioLevelIndicator(),
                  const Spacer(),
                  _buildRecordingControls(),
                  const Spacer(),
                  if (_recordingPath != null && !_isRecording && !_uploadSuccess)
                    _buildActionButtons(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: () async {
            if (await _onWillPop()) {
              if (mounted) Navigator.of(context).pop();
            }
          },
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Meeting Recording',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'with ${widget.counterpartyName}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        _buildStatusChip(),
      ],
    );
  }

  Widget _buildExecutiveSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.summarize, size: 16, color: const Color(0xFF90CAF9)),
              const SizedBox(width: 6),
              Text(
                'Executive Summary',
                style: TextStyle(
                  color: const Color(0xFF90CAF9),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.executiveSummary!,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip() {
    String label;
    Color color;
    IconData? icon;

    if (_uploadSuccess) {
      label = 'Saved!';
      color = AppTheme.accentGreen;
      icon = Icons.check_circle;
    } else if (_isRecording) {
      label = 'Recording';
      color = AppTheme.errorRed;
      icon = Icons.graphic_eq;
    } else if (_recordingPath != null) {
      label = 'Ready to save';
      color = AppTheme.warningOrange;
    } else {
      label = 'Ready';
      color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.errorRed.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.errorRed, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: AppTheme.errorRed, fontSize: 14),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _error = null),
            icon: const Icon(Icons.close, color: AppTheme.errorRed, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessMessage() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.accentGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle, color: AppTheme.accentGreen, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Recording saved successfully! Redirecting...',
              style: TextStyle(color: AppTheme.accentGreen, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioLevelIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Audio Level',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _audioLevel / 100,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(
                _audioLevel > 70
                    ? AppTheme.errorRed
                    : _audioLevel > 40
                        ? AppTheme.warningOrange
                        : AppTheme.accentGreen,
              ),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingControls() {
    return Column(
      children: [
        // Duration display
        Text(
          _formatDuration(_recordingDuration),
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 48,
            fontWeight: FontWeight.w300,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 32),
        
        // Big mic button
        if (_isInitializing)
          const SizedBox(
            width: 100,
            height: 100,
            child: CircularProgressIndicator(color: Colors.white),
          )
        else
          GestureDetector(
            onTap: (_isUploading || _uploadSuccess)
                ? null
                : (_isRecording ? _stopRecording : _startRecording),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _isRecording ? AppTheme.errorRed : AppTheme.accentGreen,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isRecording ? AppTheme.errorRed : AppTheme.accentGreen)
                        .withOpacity(0.4),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Icon(
                _isRecording ? Icons.stop : Icons.mic,
                size: 48,
                color: Colors.white,
              ),
            ),
          ),
        const SizedBox(height: 24),
        
        // Instructions
        Text(
          _isRecording
              ? 'Tap to stop recording'
              : _recordingPath != null
                  ? 'Recording complete'
                  : 'Tap to start recording',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isRecording
              ? 'Audio is being captured'
              : 'Place your device where both speakers can be heard clearly',
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isUploading ? null : _uploadRecording,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _isUploading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.cloud_upload),
            label: Text(_isUploading ? 'Uploading...' : 'Save Recording'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isUploading ? null : _clearRecording,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withOpacity(0.3)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Clear & Retry'),
          ),
        ),
      ],
    );
  }
}

