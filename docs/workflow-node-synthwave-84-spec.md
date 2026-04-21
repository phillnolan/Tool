# Workflow Node Color Spec — SynthWave 84

> Tài liệu này chuẩn hóa màu sắc cho các `WorkflowNodeKind` theo phong cách **SynthWave 84**.
> Mục tiêu là giữ cảm giác neon-retro nhất quán, ưu tiên tái sử dụng các màu đã có trong theme gốc, đồng thời giúp người dùng phân biệt nhóm chức năng bằng màu header và stroke.

---

## 1. Nguyên tắc chung

### Nền tổng thể
- **Canvas / page background:** `#262335`
- **Card / node body background:** `#2A2139`
- **Text chính:** `#FFFFFF`
- **Text phụ:** `#FFFFFF99`
- **Border trung tính:** `#495495`

### Quy ước màu
- **Header color** = màu nền nhận diện chính của node.
- **Stroke color** = màu accent để nhấn mạnh loại tác vụ.
- Ưu tiên dùng lại palette từ theme SynthWave 84 thay vì tạo màu mới.
- Chỉ dùng màu brand gốc của mạng xã hội khi node đại diện cho hành động publish lên nền tảng đó.

### Nhóm màu semantic
- **Prompt / text authoring:** tím synth `#463465`, accent tím neon `#7059AB`
- **Input / media ingest:** cyan đậm `#1D4151`, accent electric cyan `#03EDF9`
- **AI / generation:** xanh ngọc synth `#28483C`, accent mint `#72F1B8`
- **Image creative:** magenta đậm `#4A234D`, accent pink neon `#FF7EDB`
- **Video creative:** cam nâu đậm `#4B2D24`, accent coral `#F97E72`
- **Merge / transform:** tím xám `#3A2E4E`, accent lavender `#B893CE`
- **Timing / synchronization:** vàng nâu `#5A4B2A`, accent vàng neon `#FEDE5D`
- **Output / export:** teal đậm `#234345`, accent mint `#72F1B8`

---

## 2. Mapping màu theo node

| Node kind | Vai trò | Icon | Header | Stroke | Lý do chọn màu |
|---|---|---:|---|---|---|
| `prompt` | Soạn prompt đơn | `description_outlined` | `#463465` | `#7059AB` | Thuộc nhóm text authoring, tím là màu chủ đạo của SynthWave 84. |
| `promptList` | Danh sách prompt / batch prompt | `list_alt_rounded` | `#463465` | `#7059AB` | Cùng nhóm ngữ nghĩa với `prompt`, giữ đồng nhất nhận diện. |
| `uploadMedia` | Nạp ảnh/video/file vào workflow | `file_upload_outlined` | `#1D4151` | `#03EDF9` | Cyan biểu thị input kỹ thuật, dữ liệu đi vào hệ thống. |
| `geminiPrompt` | Tác vụ AI text / reasoning | `smart_toy_outlined` | `#28483C` | `#72F1B8` | Xanh ngọc + mint thể hiện AI/generative processing. |
| `generateImage` | Tạo ảnh | `image_outlined` | `#4A234D` | `#FF7EDB` | Magenta/pink là accent nổi bật nhất của SynthWave cho visual creativity. |
| `generateVideo` | Tạo video | `movie_creation_outlined` | `#4B2D24` | `#F97E72` | Coral/cam cho motion/media output, nổi bật nhưng khác image. |
| `mergeVideo` | Ghép / hợp nhất video | `merge_type_rounded` | `#3A2E4E` | `#B893CE` | Lavender tím xám biểu thị thao tác transform/composition trung gian. |
| `download` | Xuất / tải sản phẩm về | `save_alt_rounded` | `#234345` | `#72F1B8` | Teal + mint gợi cảm giác hoàn tất / output sạch. |
| `delay` | Chờ theo thời gian | `timer_outlined` | `#5A4B2A` | `#FEDE5D` | Vàng neon phù hợp semantic timing/waiting. |
| `waitForAll` | Đồng bộ nhiều nhánh | `call_merge_rounded` | `#5A4B2A` | `#FEDE5D` | Cùng ngữ nghĩa orchestration/time coordination với `delay`. |
| `postFacebook` | Đăng Facebook | `facebook_outlined` | `#1877F2` | `#8AB4F8` | Giữ màu brand Facebook để nhận diện nền tảng ngay lập tức. |
| `postYoutube` | Đăng YouTube | `play_circle_outline_rounded` | `#C00000` | `#FF0000` | Giữ đỏ thương hiệu YouTube. |
| `postTiktok` | Đăng TikTok | `music_note_outlined` | `#000000` | `#EE1D52` | Dùng nền đen + accent hồng đỏ kiểu TikTok để giữ brand recognition. |
| `postInstagram` | Đăng Instagram | `music_note_outlined` | `#000000` | `#EE1D52` | Tạm dùng cùng mapping với TikTok theo code hiện tại; nên cân nhắc gradient riêng nếu muốn khác biệt rõ hơn. |

---

## 3. Quy định UI kèm theo

### Header content
- Icon và tiêu đề node dùng màu `#FFFFFF`.
- Action icon trong header dùng `#FFFFFFCC`.
- Hover state của action icon có thể dùng overlay `#FFFFFF20`.

### Node body
- Nền body: `#2A2139`
- Viền body mặc định: `#495495`
- Viền nổi bật khi selected/focused: dùng chính `strokeColor`
- Shadow: `#2A2139`

### Connector / edge
- Đường nối mặc định: `#495495`
- Đường nối khi node được hover hoặc active: dùng `strokeColor` của node nguồn

### Badge / state colors
- Success: `#72F1B8`
- Warning: `#FEDE5D`
- Error: `#FE4450`
- Info / auxiliary: `#03EDF9`

---

## 4. Khuyến nghị tinh chỉnh

### Nên giữ nguyên
- `prompt`, `promptList`, `uploadMedia`, `geminiPrompt`, `generateImage`, `generateVideo`, `mergeVideo`, `download`, `delay`, `waitForAll` hiện đã bám rất sát palette SynthWave 84.
- Các nhóm màu này tạo phân tầng chức năng rõ ràng mà vẫn nhất quán với theme gốc.

### Nên cân nhắc cải thiện
- `postInstagram` hiện đang trùng hoàn toàn với `postTiktok` theo code hiện tại.
- Nếu muốn Instagram dễ nhận diện hơn nhưng vẫn hợp SynthWave, có thể cân nhắc:
  - `headerColor: #4A234D`
  - `strokeColor: #F97E72`
  - hoặc hỗ trợ gradient ngoài `WorkflowNodeStyle` nếu UI framework cho phép.

### Không nên làm
- Không thêm quá nhiều màu mới ngoài palette SynthWave 84 trừ các node social brand.
- Không dùng cùng một accent cho mọi node vì sẽ làm mất semantic grouping.

---

## 5. Tóm tắt mapping nhanh

```text
Prompt/Text          -> Purple / Violet
Upload/Input         -> Dark Cyan / Electric Cyan
AI/Reasoning         -> Deep Green / Mint
Image Generation     -> Plum / Neon Pink
Video Generation     -> Brown-Coral / Coral
Merge/Transform      -> Dusty Purple / Lavender
Timing/Sync          -> Brown-Yellow / Neon Yellow
Download/Export      -> Deep Teal / Mint
Social Publish       -> Brand colors
```

