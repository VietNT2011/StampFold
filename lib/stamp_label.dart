import 'package:flutter/widgets.dart';

enum StampLabel {
  composePage('Make a page', 'Ghép trang', '拼贴页面'),
  pickPageStamps('Choose stamps', 'Chọn tem', '选择邮票'),
  confirmPageStamps('Use selection', 'Dùng tem đã chọn', '使用所选邮票'),
  pageStampLimit(
    'Tap up to 8 stamps in the order you want them on the page.',
    'Chạm tối đa 8 tem theo thứ tự muốn xếp trên trang.',
    '按页面顺序点选，最多 8 枚邮票。',
  ),
  pageCaption('Page title', 'Tên trang', '页面标题'),
  pagePaper('Paper', 'Nền giấy', '纸张'),
  paperIvory('Ivory', 'Kem', '米白'),
  paperGrid('Grid paper', 'Kẻ ô', '方格纸'),
  paperKraft('Kraft', 'Giấy nâu', '牛皮纸'),
  pageLayout('Layout', 'Bố cục', '布局'),
  pageGrid('Even grid', 'Lưới đều', '均匀网格'),
  pageSpotlight('Feature first', 'Tem đầu nổi bật', '突出首枚'),
  pagePreview('Stamp page preview', 'Xem trước trang tem', '邮票页面预览'),
  sharePage('Share page PNG', 'Chia sẻ trang PNG', '分享页面 PNG'),
  pageLoadError(
    'Could not load the selected stamps.',
    'Không mở được các tem đã chọn.',
    '无法加载所选邮票。',
  ),
  pageShareError(
    'Could not share the page.',
    'Không chia sẻ được trang.',
    '无法分享页面。',
  ),
  shareStamp('Share PNG', 'Chia sẻ PNG', '分享 PNG'),
  shareStampError(
    'Could not share the stamp.',
    'Không chia sẻ được tem.',
    '无法分享邮票。',
  ),
  homeDescription(
    'Turn small moments into photo stamps.',
    'Biến khoảnh khắc đời thường thành tem ảnh.',
    '把日常的小瞬间做成照片邮票。',
  ),
  language('Language', 'Ngôn ngữ', '语言'),
  deviceLanguage('Device language', 'Theo thiết bị', '跟随系统'),
  languageSaveError(
    'Could not save the language preference.',
    'Không lưu được tùy chọn ngôn ngữ.',
    '无法保存语言设置。',
  ),
  createStamp('Create a stamp', 'Tạo tem', '制作邮票'),
  stampBooks('Stamp books', 'Sổ tem', '邮票册'),
  calendar('Calendar', 'Lịch tem', '邮票日历'),
  emptyDay('No stamps on this day.', 'Ngày này chưa có tem.', '这一天还没有邮票。'),
  today('Today', 'Hôm nay', '今天'),
  calendarError(
    'Could not open the calendar.',
    'Không mở được lịch tem.',
    '无法打开邮票日历。',
  ),
  defaultBook('Everyday moments', 'Khoảnh khắc hằng ngày', '日常瞬间'),
  newBook('New book', 'Sổ mới', '新建邮票册'),
  bookName('Book name', 'Tên sổ', '邮票册名称'),
  createBook('Create book', 'Tạo sổ', '创建邮票册'),
  cancel('Cancel', 'Hủy', '取消'),
  saveStamp('Save stamp', 'Lưu tem', '保存邮票'),
  cutStamp('Cut stamp', 'Cắt tem', '裁切邮票'),
  saveToBook('Save to a book', 'Lưu vào sổ', '保存到邮票册'),
  stampSaved('Stamp saved.', 'Đã lưu tem.', '邮票已保存。'),
  openBook('Open book', 'Mở sổ', '打开邮票册'),
  emptyBook(
    'Stamps you save will appear here.',
    'Tem đã lưu sẽ hiện ở đây.',
    '保存的邮票会显示在这里。',
  ),
  archiveError(
    'Could not access your stamp books.',
    'Không mở được sổ tem.',
    '无法打开邮票册。',
  ),
  storedStampError(
    'Could not open this stamp.',
    'Không mở được tem này.',
    '无法打开这枚邮票。',
  ),
  saveError('Could not save the stamp.', 'Không lưu được tem.', '无法保存邮票。'),
  deleteStamp('Delete stamp', 'Xóa tem', '删除邮票'),
  deletePrompt(
    'Delete this stamp from the book?',
    'Xóa tem này khỏi sổ?',
    '要从邮票册中删除这枚邮票吗？',
  ),
  deleteError('Could not delete the stamp.', 'Không xóa được tem.', '无法删除邮票。'),
  livePreview(
    'Live camera in the stamp frame',
    'Camera trực tiếp trong khung tem',
    '邮票边框内的实时取景画面',
  ),
  stampPreview('Photo stamp preview', 'Tem xem trước từ ảnh đã chọn', '照片邮票预览'),
  portrait('Portrait', 'Dọc', '竖版'),
  square('Square', 'Vuông', '方形'),
  landscape('Landscape', 'Ngang', '横版'),
  petal('Petal', 'Cánh hoa', '花瓣'),
  ticket('Ticket', 'Vé giấy', '票券'),
  postcard('Postcard', 'Bưu thiếp', '明信片'),
  zoom('Zoom', 'Thu phóng', '缩放'),
  resetCrop('Reset crop', 'Đặt lại vùng cắt', '重置裁切'),
  gallery('Gallery', 'Thư viện', '相册'),
  openingCamera('Opening camera…', 'Đang mở camera…', '正在打开相机…'),
  takePhoto('Take photo', 'Chụp ảnh', '拍照'),
  retake('Retake photo', 'Chụp lại', '重拍'),
  tryAgain('Try again', 'Thử lại', '重试'),
  noCamera('No camera available.', 'Không tìm thấy camera.', '没有可用的相机。'),
  cameraPermission(
    'Allow camera access in Settings.',
    'Cho phép dùng camera trong Cài đặt.',
    '请在设置中允许使用相机。',
  ),
  cameraError('Could not open the camera.', 'Không mở được camera.', '无法打开相机。'),
  captureError('Could not take the photo.', 'Không chụp được ảnh.', '无法拍照。'),
  photoTooLarge(
    'Choose a photo up to 24 MB.',
    'Hãy chọn ảnh tối đa 24 MB.',
    '请选择不超过 24 MB 的照片。',
  ),
  photoError(
    'Could not open the photo. Try a JPG or PNG file.',
    'Không mở được ảnh. Hãy thử một tệp JPG hoặc PNG.',
    '无法打开照片。请试用 JPG 或 PNG 格式。',
  );

  const StampLabel(this.english, this.vietnamese, this.chinese);

  final String english;
  final String vietnamese;
  final String chinese;

  String of(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'vi' => vietnamese,
        'zh' => chinese,
        _ => english,
      };
}

String stampCount(BuildContext context, int count) =>
    switch (Localizations.localeOf(context).languageCode) {
      'vi' => '$count tem',
      'zh' => '$count 枚邮票',
      _ => count == 1 ? '1 stamp' : '$count stamps',
    };
