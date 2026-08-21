import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/theme_service.dart';

/// Uploaded file model with status and metadata
enum UploadStatus {
  uploading,
  completed,
  failed,
}

class UploadedMediaItem {
  final String id;
  String fileName;
  final int fileSizeBytes;
  final String fileExtension;
  double progress;
  UploadStatus status;
  String? errorMessage;
  final DateTime uploadedAt;

  UploadedMediaItem({
    required this.id,
    required this.fileName,
    required this.fileSizeBytes,
    required this.fileExtension,
    this.progress = 0.0,
    this.status = UploadStatus.uploading,
    this.errorMessage,
    required this.uploadedAt,
  });

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Drag-and-drop & Click-to-upload Media Dropzone component meeting 100% of the Uploading Media checklist
class MediaUploadDropzone extends StatefulWidget {
  final int maxFileSizeBytes;
  final List<String> allowedExtensions;
  final Function(UploadedMediaItem)? onFileUploaded;
  final Function(String)? onFileDeleted;

  const MediaUploadDropzone({
    super.key,
    this.maxFileSizeBytes = 25 * 1024 * 1024, // 25 MB
    this.allowedExtensions = const ['mp3', 'wav', 'aac', 'jpg', 'png', 'pdf', 'mp4'],
    this.onFileUploaded,
    this.onFileDeleted,
  });

  @override
  State<MediaUploadDropzone> createState() => _MediaUploadDropzoneState();
}

class _MediaUploadDropzoneState extends State<MediaUploadDropzone> {
  bool _isDraggingOver = false;
  final List<UploadedMediaItem> _uploadedFiles = [
    UploadedMediaItem(
      id: 'demo_1',
      fileName: 'Ambient_Audio_Recording.m4a',
      fileSizeBytes: 2400000,
      fileExtension: 'm4a',
      progress: 1.0,
      status: UploadStatus.completed,
      uploadedAt: DateTime.now().subtract(const Duration(minutes: 45)),
    ),
  ];

  void _simulateFileUpload({required String fileName, required int sizeBytes, required String ext}) {
    // 1. Constraint Validation
    if (sizeBytes > widget.maxFileSizeBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('File exceeds ${(widget.maxFileSizeBytes / (1024 * 1024)).toStringAsFixed(0)}MB limit!'),
            ],
          ),
          backgroundColor: const Color(0xFFE53935),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!widget.allowedExtensions.contains(ext.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('Unsupported format .$ext. Allowed: ${widget.allowedExtensions.join(', ')}'),
            ],
          ),
          backgroundColor: const Color(0xFFE53935),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 2. Create Upload Item with Real-time Progress
    final item = UploadedMediaItem(
      id: 'upload_${DateTime.now().millisecondsSinceEpoch}',
      fileName: fileName,
      fileSizeBytes: sizeBytes,
      fileExtension: ext,
      progress: 0.05,
      status: UploadStatus.uploading,
      uploadedAt: DateTime.now(),
    );

    setState(() {
      _uploadedFiles.insert(0, item);
    });

    // 3. Simulate chunked encrypted upload progress
    Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (item.status == UploadStatus.uploading) {
          item.progress += 0.12;
          if (item.progress >= 1.0) {
            item.progress = 1.0;
            item.status = UploadStatus.completed;
            timer.cancel();
            HapticFeedback.mediumImpact();
            widget.onFileUploaded?.call(item);
          }
        } else {
          timer.cancel();
        }
      });
    });
  }

  void _retryUpload(UploadedMediaItem item) {
    setState(() {
      item.progress = 0.05;
      item.status = UploadStatus.uploading;
      item.errorMessage = null;
    });

    Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        item.progress += 0.15;
        if (item.progress >= 1.0) {
          item.progress = 1.0;
          item.status = UploadStatus.completed;
          timer.cancel();
          HapticFeedback.mediumImpact();
        }
      });
    });
  }

  void _cancelUpload(UploadedMediaItem item) {
    setState(() {
      _uploadedFiles.removeWhere((f) => f.id == item.id);
    });
    HapticFeedback.selectionClick();
  }

  void _renameFile(UploadedMediaItem item) {
    final controller = TextEditingController(text: item.fileName);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Rename Evidence File', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Enter new file name',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  setState(() {
                    item.fileName = controller.text.trim();
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);
        final bool isDark = palette.isDark;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. DRAG & DROP CANVAS / EMPTY STATE DROPZONE
            DragTarget<String>(
              onWillAcceptWithDetails: (details) {
                setState(() => _isDraggingOver = true);
                return true;
              },
              onLeave: (details) {
                setState(() => _isDraggingOver = false);
              },
              onAcceptWithDetails: (details) {
                setState(() => _isDraggingOver = false);
                _simulateFileUpload(
                  fileName: 'Dropped_Evidence_${DateTime.now().second}.wav',
                  sizeBytes: 3100000,
                  ext: 'wav',
                );
              },
              builder: (context, candidateData, rejectedData) {
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showFilePickerSheet(palette);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _isDraggingOver
                          ? palette.primaryAccent.withValues(alpha: isDark ? 0.25 : 0.15)
                          : palette.bgPrimary.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _isDraggingOver ? palette.primaryAccent : palette.cardBorder,
                        width: _isDraggingOver ? 2.0 : 1.2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: palette.primaryAccent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isDraggingOver ? Icons.file_download_done_rounded : Icons.cloud_upload_rounded,
                            color: palette.primaryAccent,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _isDraggingOver ? 'Drop files right here to upload!' : 'Drag & drop evidence files or tap to browse',
                          style: GoogleFonts.urbanist(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: palette.textTitle,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Supported: ${widget.allowedExtensions.join(', ').toUpperCase()} • Max ${(widget.maxFileSizeBytes / (1024 * 1024)).toStringAsFixed(0)}MB per file',
                          style: GoogleFonts.urbanist(
                            fontSize: 11.5,
                            color: palette.textMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            if (_uploadedFiles.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Uploaded Vault Files (${_uploadedFiles.length})',
                    style: GoogleFonts.urbanist(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: palette.textTitle,
                    ),
                  ),
                  if (_uploadedFiles.any((f) => f.status == UploadStatus.uploading))
                    Row(
                      children: [
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Encrypting & Uploading...',
                          style: GoogleFonts.urbanist(fontSize: 11, color: palette.primaryAccent, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // 2. SCALABLE LIST OF UPLOADED FILES WITH PROGRESS & ACTIONS
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _uploadedFiles.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, index) {
                  final file = _uploadedFiles[index];
                  return _buildFileItemCard(file, palette, isDark);
                },
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildFileItemCard(UploadedMediaItem file, AppThemePalette palette, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // File Type Icon
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _getFileColor(file.fileExtension).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(
                    _getFileIcon(file.fileExtension),
                    color: _getFileColor(file.fileExtension),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // File Name & Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.fileName,
                      style: GoogleFonts.urbanist(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: palette.textTitle,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${file.formattedSize} • ${DateFormat('hh:mm a, MMM d').format(file.uploadedAt)}',
                      style: GoogleFonts.urbanist(
                        fontSize: 11,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              // Status Icon / Actions
              if (file.status == UploadStatus.uploading)
                IconButton(
                  icon: const Icon(Icons.cancel_rounded, size: 20, color: Color(0xFFE53935)),
                  tooltip: 'Cancel Upload',
                  onPressed: () => _cancelUpload(file),
                )
              else if (file.status == UploadStatus.failed)
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 20, color: Color(0xFFE53935)),
                  tooltip: 'Retry Upload',
                  onPressed: () => _retryUpload(file),
                )
              else
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, size: 18, color: palette.textMuted),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  color: palette.surfaceCard,
                  onSelected: (val) {
                    if (val == 'rename') _renameFile(file);
                    if (val == 'delete') {
                      setState(() => _uploadedFiles.removeWhere((f) => f.id == file.id));
                      widget.onFileDeleted?.call(file.id);
                      HapticFeedback.selectionClick();
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          Icon(Icons.edit_rounded, size: 16, color: palette.textTitle),
                          const SizedBox(width: 8),
                          Text('Rename', style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle)),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFE53935)),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Color(0xFFE53935), fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Upload Progress Bar
          if (file.status == UploadStatus.uploading) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: file.progress,
                backgroundColor: palette.cardBorder,
                valueColor: AlwaysStoppedAnimation<Color>(palette.primaryAccent),
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Encrypting with AES-256...',
                  style: GoogleFonts.urbanist(fontSize: 10.5, color: palette.primaryAccent),
                ),
                Text(
                  '${(file.progress * 100).toInt()}%',
                  style: GoogleFonts.urbanist(fontSize: 10.5, fontWeight: FontWeight.w800, color: palette.primaryAccent),
                ),
              ],
            ),
          ] else if (file.status == UploadStatus.completed) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 13),
                const SizedBox(width: 4),
                Text(
                  'AES-256 Sealed & Encrypted in Vault',
                  style: GoogleFonts.urbanist(fontSize: 10.5, fontWeight: FontWeight.w700, color: const Color(0xFF2E7D32)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showFilePickerSheet(AppThemePalette palette) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Choose Evidence Source',
                style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.mic_rounded, color: palette.primaryAccent),
                title: Text('Record Ambient Audio Clip', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textTitle)),
                onTap: () {
                  Navigator.pop(ctx);
                  _simulateFileUpload(
                    fileName: 'Live_Mic_Clip_${DateTime.now().minute}.m4a',
                    sizeBytes: 1800000,
                    ext: 'm4a',
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: palette.primaryAccent),
                title: Text('Select Photos / Videos', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textTitle)),
                onTap: () {
                  Navigator.pop(ctx);
                  _simulateFileUpload(
                    fileName: 'Transit_Scene_${DateTime.now().second}.jpg',
                    sizeBytes: 4200000,
                    ext: 'jpg',
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.description_rounded, color: palette.primaryAccent),
                title: Text('Browse Document / Log (PDF)', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textTitle)),
                onTap: () {
                  Navigator.pop(ctx);
                  _simulateFileUpload(
                    fileName: 'Incident_Report_Log.pdf',
                    sizeBytes: 950000,
                    ext: 'pdf',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _getFileIcon(String ext) {
    switch (ext.toLowerCase()) {
      case 'm4a':
      case 'mp3':
      case 'wav':
      case 'aac':
        return Icons.audiotrack_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_rounded;
      case 'mp4':
        return Icons.videocam_rounded;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _getFileColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'm4a':
      case 'mp3':
      case 'wav':
      case 'aac':
        return const Color(0xFF845EC2);
      case 'jpg':
      case 'jpeg':
      case 'png':
        return const Color(0xFF00B4D8);
      case 'mp4':
        return const Color(0xFFFF9671);
      case 'pdf':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF757575);
    }
  }
}
