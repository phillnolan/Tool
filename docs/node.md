### Prompt
- cho phép nhập text khi double click
- chức năng: chứa text
- chỉ cho phép đúng 2 node prompt khác kết nối đến và có 2 kiểu kết nối là top và bottom. Khi kết nối vào top thì chèn input vào đầu còn bottom thì vào cuối
- output là text prompt
### List prompt (loại bỏ)
### Upload Media
- cho phép tải 1 ảnh hoặc video
- chức năng: chứa ảnh hoặc video
- không cho phép node nào kết nối đến
- output là ảnh hoặc video
### Generated Prompt
- cho phép 1 node prompt và 1 hoặc nhiều node Upload Media (chỉ cho phép node chứa ảnh) kết nối đến làm input
- chức năng: dùng các input để gọi api tạo ra prompt
- đối với node Upload Media khi kết nối thì mỗi kết nối phải trên 1 dot và thứ tự của ảnh cũng phải theo đó
- cho phép điều chỉnh model
- output là 1 prompt
### Generated Image
- cho phép 1 node prompt và 1 hoặc nhiều node Upload Media (chỉ cho phép node chứa ảnh) kết nối đến làm input
- chức năng: dùng các input để gọi api tạo ra ảnh
- đối với node Upload Media khi kết nối thì mỗi kết nối phải trên 1 dot và thứ tự của ảnh cũng phải theo đó
- cho phép điều chỉnh model, radio, quality, số lượng
- output là ảnh
### Generated Video
- cho phép 1 node prompt và 1 hoặc nhiều node Upload Media (chỉ cho phép node chứa ảnh) kết nối đến làm input
- chức năng: dùng các input để gọi api tạo ra video
- đối với node Upload Media khi kết nối thì mỗi kết nối phải trên 1 dot và thứ tự của ảnh cũng phải theo đó đồng thời có 2 kiểu kết nối là start frame và end frame
- cho phép điều chỉnh model, radio, quality, số lượng và thời lượng
- output là video
### Merge Video
- cho phép nhiều node Upload Media (chỉ cho phép node chứa video) kết nối đến
- chức năng: ghép các video lại với nhau
- mỗi dot là 1 video và ghép tuần tự từ trên xuống
- output là video
### Delay
- cho phép tất cả các node kết nối đến
- mỗi node kết nối đến là 1 dot và tạo ra 1 dot nằm cùng hàng làm đầu ra chính là input nhận từ node đó
- chức năng: tạm dừng một khoảng thời gian được nhập. Tính bằng giây
- double click để nhập và chỉ cho phép nhập số nguyên
### Wait
- cho phép tất cả các node kết nối đến
- mỗi node kết nối đến là 1 dot và tạo ra 1 dot nằm cùng hàng làm đầu ra chính là input nhận từ node đó
- chức năng: khi nhận được toàn bộ input từ các node kết nối đến mới bắt đầu gửi input đến các node sau 
### Dowload
- cho phép các node Prompt, Upload Media, Generated Prompt, Generated Image, Generated Video, Merge Video, Delay, Wait kết nối đến
- double click để nhập url trên máy về
- chỉ cho phép 1 node kết nối đến
- chức năng: tải input về nơi được chỉ định
### Post Instagram (làm sau)
### Post Tiktok (làm sau)
### Post Facebook (làm sau)
### Post Youtube (làm sau)
### Khung Frame
- Cho phép kéo thả để resize
- Chức năng: chỉ chạy các node trong khung Frame
- không có kết nối đối với node này