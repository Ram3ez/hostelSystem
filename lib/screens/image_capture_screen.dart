import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
// Custom conditional imports or removed completely for cross-platform support.
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:image_picker/image_picker.dart';
import '../constants.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:io' as io;
import 'package:path_provider/path_provider.dart';

class ImageCaptureScreen extends StatefulWidget {
  const ImageCaptureScreen({super.key});

  @override
  State<ImageCaptureScreen> createState() => _ImageCaptureScreenState();
}

class _ImageCaptureScreenState extends State<ImageCaptureScreen> {
  CameraController? _controller;
  XFile? _imageFile;
  String? _actionType;
  bool _isCameraInitialized = false;
  bool _isUploading = false;
  String? _cameraInitError;
  String? _recognizedRollNumber;
  late final Client _appwriteClient;
  late final Databases _databases;
  late final Account _account;
  final GlobalKey _previewKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeAppwrite();
  }

  void _initializeAppwrite() async {
    _appwriteClient = Client()
        .setEndpoint(AppConstants.appwriteEndpoint)
        .setProject(AppConstants.appwriteProjectId);
    _databases = Databases(_appwriteClient);
    _account = Account(_appwriteClient);

    try {
      // Create an anonymous session to ensure we are authorized for the 'Any' role
      await _account.createAnonymousSession();
      print("Anonymous session created successfully.");
    } catch (e) {
      // Session might already exist or there's an issue; we can proceed if it's already active
      print("Anonymous session check: $e");
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw Exception(
            'Timeout waiting for cameras. Check if browser permissions are granted or if a camera is connected.',
          );
        },
      );
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _cameraInitError = 'No cameras available on this device.';
          });
        }
        return;
      }

      // Try to find front camera
      CameraDescription? frontCamera;
      for (var camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          frontCamera = camera;
          break;
        }
      }

      final cameraToUse = frontCamera ?? cameras.first;

      _controller = CameraController(
        cameraToUse,
        defaultTargetPlatform == TargetPlatform.windows
            ? ResolutionPreset.max
            : ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw Exception(
            'Timeout initializing camera controller. The browser might be blocking the video stream.',
          );
        },
      );
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _cameraInitError = null;
        });
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      if (mounted) {
        setState(() {
          _cameraInitError =
              'Camera error: $e\n\nOn the web, camera access requires localhost or HTTPS.';
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _actionType ??=
        ModalRoute.of(context)?.settings.arguments as String? ?? 'Capture';
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    try {
      final XFile photo = await _controller!.takePicture();
      setState(() {
        _imageFile = photo;
      });
    } catch (e) {
      // Windows hardware fallback: If the camera refuses to lock the photo pin
      // (a very common Windows driver limitation), we forcibly capture a high-res
      // screenshot of the running video preview feed instead of completely failing!
      if (defaultTargetPlatform == TargetPlatform.windows &&
          e.toString().contains('CameraAccessDenied')) {
        try {
          final boundary =
              _previewKey.currentContext?.findRenderObject()
                  as RenderRepaintBoundary?;
          if (boundary != null) {
            final image = await boundary.toImage(pixelRatio: 2.0);
            final byteData = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (byteData != null) {
              final bytes = byteData.buffer.asUint8List();
              if (mounted) {
                setState(() {
                  _imageFile = XFile.fromData(
                    bytes,
                    name: 'fallback_capture.png',
                    mimeType: 'image/png',
                  );
                });

                // Auto-save to Downloads folder on Windows Desktop
                if (!kIsWeb &&
                    defaultTargetPlatform == TargetPlatform.windows) {
                  try {
                    final downloadsDir = await getDownloadsDirectory();
                    if (downloadsDir != null) {
                      final timestamp = DateTime.now().millisecondsSinceEpoch;
                      final filePath =
                          '${downloadsDir.path}/fallback_capture_$timestamp.png';
                      final file = io.File(filePath);
                      await file.writeAsBytes(bytes);
                      debugPrint('Fallback image saved to: $filePath');

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Saved to Downloads: fallback_capture_$timestamp.png',
                            ),
                          ),
                        );
                      }
                    }
                  } catch (saveError) {
                    debugPrint('Failed to save to downloads: $saveError');
                  }
                }
              }
              return; // Success via fallback!
            }
          }
        } catch (fallbackError) {
          debugPrint('Software fallback failed: $fallbackError');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to take picture: $e')));
      }
    }
  }

  void _retakePicture() {
    setState(() {
      _imageFile = null;
    });
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null && mounted) {
        setState(() {
          _imageFile = image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
      }
    }
  }

  Future<void> _submitImage() async {
    if (_imageFile == null) return;

    setState(() {
      _isUploading = true;
    });

    try {
      // 1. Upload the file to the Gradio space
      print("Sending");
      var uploadRequest = http.MultipartRequest(
        'POST',
        Uri.parse('https://r1shab-face-det.hf.space/gradio_api/upload'),
      );

      final bytes = await _imageFile!.readAsBytes();
      uploadRequest.files.add(
        http.MultipartFile.fromBytes(
          'files',
          bytes,
          filename: _imageFile!.name.isNotEmpty
              ? _imageFile!.name
              : 'image.jpg',
        ),
      );
      print("test");
      var uploadResponse = await uploadRequest.send();
      print("sent");
      if (uploadResponse.statusCode != 200) {
        throw Exception(
          'Failed to upload image. Status: ${uploadResponse.statusCode}',
        );
      }
      var uploadResponseBody = await uploadResponse.stream.bytesToString();
      var uploadPaths = jsonDecode(uploadResponseBody) as List;
      if (uploadPaths.isEmpty) throw Exception('No file path returned');
      String serverPath = uploadPaths[0] as String;

      // 2. Call the recognize API
      var recognizeResponse = await http.post(
        Uri.parse('https://r1shab-face-det.hf.space/gradio_api/call/recognize'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "data": [
            {
              "path": serverPath,
              "meta": {"_type": "gradio.FileData"},
            },
          ],
        }),
      );

      if (recognizeResponse.statusCode != 200) {
        throw Exception(
          'API call failed. Status: ${recognizeResponse.statusCode}',
        );
      }
      var eventData = jsonDecode(recognizeResponse.body);
      String eventId = eventData['event_id'];

      // 3. Listen to the stream for the result
      var streamRequest = http.Request(
        'GET',
        Uri.parse(
          'https://r1shab-face-det.hf.space/gradio_api/call/recognize/$eventId',
        ),
      );
      var streamResponse = await http.Client().send(streamRequest);

      String? resultData;
      await for (var lineStr
          in streamResponse.stream
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (lineStr.startsWith('data: ') && lineStr.trim() != 'data: null') {
          resultData = lineStr.substring(6);
          print(resultData);
        }
      }

      if (mounted) {
        setState(() {
          _isUploading = false;
        });

        String displayResult = 'No face detected';
        if (resultData != null) {
          try {
            var parsed = jsonDecode(resultData);
            if (parsed is List && parsed.isNotEmpty) {
              displayResult = parsed[0].toString();
            } else {
              displayResult = parsed.toString();
            }
          } catch (_) {
            displayResult = resultData;
          }
        }

        String? extractedRollNumber;
        if (displayResult.contains('(score:')) {
          String namePart = displayResult.split('(score:')[0].trim();
          if (namePart.toLowerCase() != 'unknown' && namePart.isNotEmpty) {
            extractedRollNumber = namePart;
          }
        }

        // Store it in the state variable
        _recognizedRollNumber = extractedRollNumber;
        print("Extracted Roll Number: $_recognizedRollNumber");

        // Conditional Database Action: Search then Update or Create
        if (_recognizedRollNumber != null) {
          try {
            // 1. Search for an existing document with this roll number
            final searchResult = await _databases.listDocuments(
              databaseId: '69cb970a000853f23489',
              collectionId: 'outing',
              queries: [Query.equal('roll_no', _recognizedRollNumber!)],
            );

            // Use UTC time so that Appwrite console can correctly calculate your Local time (+5:30)
            String currentTime = DateTime.now().toUtc().toIso8601String();

            String statusMessage = "";

            // 2. Look for an "Open" outing (where in_time is null)
            dynamic openOuting;
            for (var doc in searchResult.documents) {
              if (doc.data['in_time'] == null || doc.data['in_time'] == "") {
                openOuting = doc;
                break;
              }
            }

            if (openOuting != null) {
              // 3. User is "Out" -> Mark as "In" (Update)
              await _databases.updateDocument(
                databaseId: '69cb970a000853f23489',
                collectionId: 'outing',
                documentId: openOuting.$id,
                data: {'in_time': currentTime},
              );

              // Sync status to student_details
              try {
                await _databases.updateDocument(
                  databaseId: '69cb970a000853f23489',
                  collectionId: 'student_details',
                  documentId: _recognizedRollNumber!,
                  data: {'is_out': false},
                );
              } catch (e) {
                print("Note: Could not update student_details (In): $e");
              }

              statusMessage = "CHECK-IN SUCCESSFUL";
              print("Successfully recorded IN-time for $_recognizedRollNumber");
            } else {
              // 4. No open outing -> Mark as "Out" (Create New)
              await _databases.createDocument(
                databaseId: '69cb970a000853f23489',
                collectionId: 'outing',
                documentId: ID.unique(),
                data: {
                  'roll_no': _recognizedRollNumber,
                  'out_time': currentTime,
                },
              );

              // Sync status to student_details
              try {
                await _databases.updateDocument(
                  databaseId: '69cb970a000853f23489',
                  collectionId: 'student_details',
                  documentId: _recognizedRollNumber!,
                  data: {'is_out': true},
                );
              } catch (e) {
                print("Note: Could not update student_details (Out): $e");
              }

              statusMessage = "CHECK-OUT SUCCESSFUL";
              print(
                "Successfully recorded OUT-time for $_recognizedRollNumber",
              );
            }

            // Append status to display result
            displayResult = "$displayResult\n\n$statusMessage";
          } catch (dbError) {
            print("Error saving to database: $dbError");
            /* if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Database error: $dbError')),
              );
            } */
          }
        }

        // Show result dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Recognition Result'),
            content: Text(displayResult),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context, displayResult);
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_actionType Image Capture'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _imageFile != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            FutureBuilder<Uint8List>(
                              future: _imageFile!.readAsBytes(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  );
                                }
                                if (snapshot.hasError || !snapshot.hasData) {
                                  return const Center(
                                    child: Icon(
                                      Icons.error,
                                      color: Colors.red,
                                      size: 40,
                                    ),
                                  );
                                }
                                return Image.memory(
                                  snapshot.data!,
                                  fit: BoxFit.cover,
                                );
                              },
                            ),
                            if (_isUploading)
                              Container(
                                color: Colors.black54,
                                child: const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircularProgressIndicator(
                                        color: Colors.white,
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        'Analyzing...',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        )
                      : (_isCameraInitialized && _controller != null
                            ? RepaintBoundary(
                                key: _previewKey,
                                child: CameraPreview(_controller!),
                              )
                            : _cameraInitError != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(
                                    _cameraInitError!,
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 16,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )),
                ),
              ),
              const SizedBox(height: 24),
              if (_imageFile == null)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isCameraInitialized ? _takePicture : null,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text(
                          'Take Picture',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.upload_file),
                        label: const Text(
                          'Upload Image',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isUploading ? null : _retakePicture,
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                          'Retake',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isUploading ? null : _submitImage,
                        icon: const Icon(Icons.check),
                        label: const Text(
                          'Submit',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
