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

  final List<XFile> _captured = [];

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

      if (cameras.isEmpty) {
        throw Exception('No se encontró ninguna cámara.');
      }

      final backCamera = cameras.where(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );

      final selectedCamera =
          backCamera.isNotEmpty ? backCamera.first : cameras.first;

      final newController = CameraController(
        selectedCamera,
        ResolutionPreset.max,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await newController.initialize();

      if (!mounted) {
        await newController.dispose();
        return;
      }

      setState(() {
        controller = newController;
        initializing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        initializing = false;
      });
    }
  }

  Future<void> _capture() async {
    final camera = controller;

    if (camera == null ||
        !camera.value.isInitialized ||
        takingPhoto ||
        saving) {
      return;
    }

    setState(() {
      takingPhoto = true;
    });

    try {
      final photo = await camera.takePicture();

      if (!mounted) return;

      setState(() {
        _captured.add(photo);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al tomar la fotografía: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          takingPhoto = false;
        });
      }
    }
  }

  void _removePhoto(int index) {
    if (saving) return;

    setState(() {
      _captured.removeAt(index);
    });
  }

  Future<void> _saveAll() async {
    if (_captured.isEmpty || saving || takingPhoto) return;

    setState(() {
      saving = true;
    });

    int savedCount = 0;

    try {
      while (_captured.isNotEmpty) {
        final photo = _captured.first;

        final bytes = await photo.readAsBytes();

        // Parámetros nombrados, como exige DatasetService.
        await widget.dataset.savePhoto(
          category: widget.category,
          bytes: bytes,
        );

        if (!mounted) return;

        setState(() {
          _captured.removeAt(0);
        });

        savedCount++;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$savedCount fotografías guardadas en ${widget.category}.',
          ),
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al guardar. '
            'Guardadas: $savedCount. '
            'Pendientes: ${_captured.length}. '
            'Error: $e',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Future<bool> _confirmLeave() async {
    if (_captured.isEmpty) return true;

    if (saving) return false;

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('¿Descartar fotografías?'),
          content: Text(
            'Tienes ${_captured.length} fotografías sin guardar. '
            'Si sales ahora, se perderán.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('CONTINUAR'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('DESCARTAR'),
            ),
          ],
        );
      },
    );

    return shouldLeave ?? false;
  }

  Future<void> _handleBack() async {
    if (saving) return;

    final canLeave = await _confirmLeave();

    if (canLeave && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = controller;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Collect ${widget.category}'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: saving ? null : _handleBack,
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _buildCameraPreview(camera),
              ),
              _buildPhotoCounter(),
              _buildThumbnailSection(),
              _buildControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPreview(CameraController? camera) {
    if (initializing) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No se pudo iniciar la cámara:\n$error',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (camera == null || !camera.value.isInitialized) {
      return const Center(
        child: Text('Cámara no disponible'),
      );
    }

    return Container(
      width: double.infinity,
      color: Colors.black,
      child: Center(
        child: CameraPreview(camera),
      ),
    );
  }

  Widget _buildPhotoCounter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          const Icon(Icons.photo_library_outlined),
          const SizedBox(width: 8),
          Text(
            'PHOTOS READY: ${_captured.length}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Spacer(),
          if (_captured.isNotEmpty)
            Text(
              'Not saved yet',
              style: TextStyle(
                color: Colors.orange.shade800,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildThumbnailSection() {
    if (_captured.isEmpty) {
      return const SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'Your photos will appear here',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _captured.length,
        itemBuilder: (context, index) {
          final photo = _captured[index];

          return Container(
            width: 82,
            margin: const EdgeInsets.only(
              right: 10,
              bottom: 8,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(photo.path),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  left: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                if (!saving)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: GestureDetector(
                      onTap: () => _removePhoto(index),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildControls() {
    final cameraReady = controller != null && controller!.value.isInitialized;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton.icon(
              onPressed: cameraReady && !takingPhoto && !saving && error == null
                  ? _capture
                  : null,
              icon: takingPhoto
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.camera_alt),
              label: Text(
                takingPhoto ? 'TAKING PHOTO...' : 'TAKE PHOTO',
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: _captured.isNotEmpty && !saving && !takingPhoto
                  ? _saveAll
                  : null,
              icon: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_alt),
              label: Text(
                saving ? 'SAVING...' : 'SAVE ALL (${_captured.length})',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
