import 'package:flutter/widgets.dart';

enum StampLabel {
  homeDescription(
    'Turn small moments into photo stamps.',
    'Biến khoảnh khắc đời thường thành tem ảnh.',
  ),
  createStamp('Create a stamp', 'Tạo tem'),
  livePreview(
    'Live camera in the stamp frame',
    'Camera trực tiếp trong khung tem',
  ),
  stampPreview('Photo stamp preview', 'Tem xem trước từ ảnh đã chọn'),
  portrait('Portrait', 'Dọc'),
  square('Square', 'Vuông'),
  landscape('Landscape', 'Ngang'),
  petal('Petal', 'Cánh hoa'),
  ticket('Ticket', 'Vé giấy'),
  postcard('Postcard', 'Bưu thiếp'),
  zoom('Zoom', 'Thu phóng'),
  resetCrop('Reset crop', 'Đặt lại vùng cắt'),
  gallery('Gallery', 'Thư viện'),
  openingCamera('Opening camera…', 'Đang mở camera…'),
  takePhoto('Take photo', 'Chụp ảnh'),
  retake('Retake photo', 'Chụp lại'),
  tryAgain('Try again', 'Thử lại'),
  noCamera('No camera available.', 'Không tìm thấy camera.'),
  cameraPermission(
    'Allow camera access in Settings.',
    'Cho phép dùng camera trong Cài đặt.',
  ),
  cameraError('Could not open the camera.', 'Không mở được camera.'),
  captureError('Could not take the photo.', 'Không chụp được ảnh.'),
  photoTooLarge('Choose a photo up to 24 MB.', 'Hãy chọn ảnh tối đa 24 MB.'),
  photoError(
    'Could not open the photo. Try a JPG or PNG file.',
    'Không mở được ảnh. Hãy thử một tệp JPG hoặc PNG.',
  );

  const StampLabel(this.english, this.vietnamese);

  final String english;
  final String vietnamese;

  String of(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'vi'
      ? vietnamese
      : english;
}
