import 'package:flutter/widgets.dart';

enum StampLabel {
  homeDescription(
    'Turn small moments into photo stamps.',
    'Biến khoảnh khắc đời thường thành tem ảnh.',
  ),
  language('Language', 'Ngôn ngữ'),
  deviceLanguage('Device language', 'Theo thiết bị'),
  languageSaveError(
    'Could not save the language preference.',
    'Không lưu được tùy chọn ngôn ngữ.',
  ),
  createStamp('Create a stamp', 'Tạo tem'),
  stampBooks('Stamp books', 'Sổ tem'),
  calendar('Calendar', 'Lịch tem'),
  emptyDay('No stamps on this day.', 'Ngày này chưa có tem.'),
  today('Today', 'Hôm nay'),
  calendarError('Could not open the calendar.', 'Không mở được lịch tem.'),
  defaultBook('Everyday moments', 'Khoảnh khắc hằng ngày'),
  newBook('New book', 'Sổ mới'),
  bookName('Book name', 'Tên sổ'),
  createBook('Create book', 'Tạo sổ'),
  cancel('Cancel', 'Hủy'),
  saveStamp('Save stamp', 'Lưu tem'),
  cutStamp('Cut stamp', 'Cắt tem'),
  saveToBook('Save to a book', 'Lưu vào sổ'),
  stampSaved('Stamp saved.', 'Đã lưu tem.'),
  openBook('Open book', 'Mở sổ'),
  emptyBook('Stamps you save will appear here.', 'Tem đã lưu sẽ hiện ở đây.'),
  archiveError('Could not access your stamp books.', 'Không mở được sổ tem.'),
  storedStampError('Could not open this stamp.', 'Không mở được tem này.'),
  saveError('Could not save the stamp.', 'Không lưu được tem.'),
  deleteStamp('Delete stamp', 'Xóa tem'),
  deletePrompt('Delete this stamp from the book?', 'Xóa tem này khỏi sổ?'),
  deleteError('Could not delete the stamp.', 'Không xóa được tem.'),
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

String stampCount(BuildContext context, int count) {
  if (Localizations.localeOf(context).languageCode == 'vi') return '$count tem';
  return count == 1 ? '1 stamp' : '$count stamps';
}
