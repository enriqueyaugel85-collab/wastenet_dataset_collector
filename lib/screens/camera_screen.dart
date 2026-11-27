import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../services/dataset_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    required this.category,
    required this.dataset,
  });

  final String category;
  final DatasetService dataset;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  XFile? captured;
  bool initializing = true;
  bool takingPhoto = false;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw Exception('No camera was found.');
      final back = cameras.where(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
      final selected = back.isNotEmpty ? back.first : cameras.first;
      final next = CameraController(
        selected,
        ResolutionPreset.max,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await next.initialize();
      if (!mounted) {
        await next.dispose();
        return;
      }
      setState(() {
        controller = next;
        initializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          initializing = false;
        });
      }
    }
  }

  Future<void> _capture() async {
    final cam = controller;
    if (cam == null || !cam.value.isInitialized || takingPhoto) return;
    setState(() => takingPhoto = true);
    try {
      final photo = await cam.takePicture();
      if (mounted) setState(() => captured = photo);
    } catch (e) {
      _show('Could not take photo: $e');
    } finally {
      if (mounted) setState(() => takingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (captured == null || saving) return;
    setState(() => saving = true);
    try {
      final bytes = await captured!.readAsBytes();
      await widget.dataset.savePhoto(category: widget.category, bytes: bytes);
      if (!mounted) return;
      _show('Photo saved to ${widget.category}.');
      Navigator.of(context).pop();
    } catch (e) {
      _show('Could not save photo: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cam = controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.category),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: initializing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : error != null
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(error!,
                                style: const TextStyle(color: Colors.white)),
                          )
                        : captured != null
                            ? InteractiveViewer(
                                child: Image.file(
                                  File(captured!.path),
                                  fit: BoxFit.contain,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              )
                            : (cam != null && cam.value.isInitialized)
                                ? CameraPreview(cam)
                                : const Text('Camera unavailable',
                                    style: TextStyle(color: Colors.white)),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              decoration: const BoxDecoration(
                color: Color(0xFF111111),
                border: Border(top: BorderSide(color: Colors.white12)),
              ),
              child: captured == null
                  ? Column(
                      children: [
                        const Text('Position one object in the frame',
                            style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 18),
                        GestureDetector(
                          onTap: initializing || error != null || takingPhoto
                              ? null
                              : _capture,
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 5),
                            ),
                            child: takingPhoto
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 3),
                                  )
                                : const Center(
                                    child: CircleAvatar(
                                      radius: 29,
                                      backgroundColor: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        const Text('Review your photograph',
                            style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: saving
                                    ? null
                                    : () => setState(() => captured = null),
                                child: const Text('RETAKE'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                onPressed: saving ? null : _save,
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF168451)),
                                child: Text(saving ? 'SAVING…' : 'SAVE PHOTO'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
