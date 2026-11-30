import 'package:flutter/widgets.dart';

enum StampLabel {
  editorTitle('Make a photo stamp', 'Tạo tem ảnh'),
  chooseFormat('Choose a JPG or PNG photo.', 'Chọn một ảnh JPG hoặc PNG.'),
  adjustPhoto(
    'Drag the photo to reframe it.',
    'Kéo ảnh trong khung để căn lại.',
  ),
  emptyFrame('Empty stamp frame', 'Khung tem trống'),
  stampPreview('Photo stamp preview', 'Tem xem trước từ ảnh đã chọn'),
  frame('Stamp frame', 'Khung tem'),
  portrait('Portrait', 'Dọc'),
  square('Square', 'Vuông'),
  zoom('Zoom', 'Thu phóng'),
  resetCrop('Reset crop', 'Đặt lại vùng cắt'),
  openingPhoto('Opening photo…', 'Đang mở ảnh…'),
  choosePhoto('Choose photo', 'Chọn ảnh'),
  changePhoto('Change photo', 'Đổi ảnh'),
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
