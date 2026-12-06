# INKBAY — Sách trắng

**Phiên bản 2.0 — Tháng 12/2026**

**Tài liệu gốc:** tiếng Anh (`en`). Mười một ngôn ngữ được ghim còn lại là bản dịch đầy đủ của văn bản này. Khi bản dịch và tài liệu này có điểm khác nhau, tài liệu này là bản có hiệu lực.

**Phạm vi:** sản phẩm, đơn vị tiền tệ, hệ thống cọc và rà soát, hệ thống ngôn ngữ và các quy tắc vận hành của INKBAY.

**Những gì thay đổi so với bản 1.0:** ấn bản này khớp với CLIENT đã phát hành. Các thay đổi nổi bật là cổng kiểm duyệt theo nhân sự từng ngôn ngữ và hàng đợi tố cáo treo, hội đồng mù với ca bỏ phiếu 24 giờ, lý do tố cáo thứ tư `Lý do khác (tự nhập)`, luồng tố cáo bản dịch, phiên đánh giá tuyển dịch (nền 200 INK, 2 INK mỗi lượt đánh giá, kéo dài 10 ngày), cửa sổ khiếu nại 72 giờ, và chứng chỉ kiểm duyệt chỉ áp dụng cho đúng một ngôn ngữ.

---

## 0. Tóm tắt điều hành

INKBAY là nền tảng đọc và sáng tạo dành cho truyện dài, được xây quanh đúng hai định dạng nội dung: `NOVEL` (truyện chữ) và `COMIC` (truyện tranh). Không có bất kỳ lớp âm thanh nào. Không thuyết minh, không chuyển văn bản thành giọng nói, không có đường tải âm thanh lên, không có trình phát âm thanh và không có nút nghe. Khái ước nội dung chỉ gồm văn bản và hình ảnh tuần tự.

INKBAY được trả bằng Pi và ghi sổ bằng INK theo tỷ giá cố định **100 INK = 1 Pi**. INK không phải token nền tảng và không bao giờ được tặng miễn phí. INK chỉ được tạo khi có Pi nạp vào (1 Pi thành 100 INK) và chỉ bị hủy khi INK được rút ra (100 INK thành 1 Pi, trừ phí mạng 0.01 Pi). Không có airdrop, không có thưởng chào mừng, không đào, không lãi stake và không in thưởng. Mọi khoản hoàn trả, giải thưởng, giải phóng cọc và chia thưởng kiểm duyệt đều được trả từ lượng INK đã tồn tại trên sổ cái.

Quy tắc doanh thu được công bố và cố định: **90% của mỗi lượt mở khóa chương trả phí thuộc về phía sáng tạo, 9% cho vận hành nền tảng và 1% cho chương trình mã mời.** Phí gộp của nền tảng là 10%, và khoản hoa hồng mời 1% được trích ra từ chính khoản phí đó chứ không cộng thêm lên trên. Khi chương thuộc một bản dịch, tác giả và dịch giả chia 90% của phía sáng tạo theo tỷ lệ tác giả đã công bố trong tin tuyển dụng — phần dịch giả từ 10% đến 80% theo bước 1 điểm, tác giả nhận phần còn lại. Mức 10% của nền tảng không bao giờ thay đổi.

Niềm tin được bảo đảm bằng tiền chứ không bằng lời hứa. Xuất bản một truyện khóa **1.000 INK cọc trong 90 ngày**. Ứng tuyển dịch một tác phẩm khóa **200 INK**, khoản này đồng thời là nền của quỹ đánh giá. Gửi tố cáo bản gốc khóa **20 INK**. Bỏ phiếu kiểm duyệt khóa **5 INK**. Bỏ phiếu đánh giá ứng viên trong một phiên tuyển dịch khóa **2 INK**. Gửi khiếu nại khóa **100 INK**. Một vi phạm được xác nhận sẽ mất cọc truyện và chia quỹ thu được **20% cho người tố cáo đúng và 80% cho người kiểm duyệt đúng**; mọi độc giả đã trả tiền cho tác phẩm bị ảnh hưởng đều được hoàn đủ. Doanh thu mở khóa bị khóa trong **90 ngày**, đúng bằng khoảng thời gian có thể phát hiện vi phạm và thu hồi tiền.

Năng lực kiểm duyệt là một điều kiện mở, không phải giả định. Trung tâm tố cáo của một ngôn ngữ chỉ mở khi ngôn ngữ đó có **ít nhất 20 chứng chỉ kiểm duyệt đơn ngữ đang ACTIVE**. Trước mốc đó, các đơn tố cáo hợp lệ nằm trong **hàng đợi treo** — không thu cọc, tác phẩm vẫn hiển thị đầy đủ, và không có thời hạn chờ; hàng đợi kích hoạt ngay khi đủ nhân sự. Vụ đã mở được quyết bởi một **hội đồng mù** có số ghế phân theo bậc kiểm duyệt, mỗi ghế bỏ phiếu trong **ca 24 giờ**.

Ba lớp ngôn ngữ được tách biệt nghiêm ngặt. **Lớp 1** là ngôn ngữ giao diện, đổi ngay lập tức trong Hồ sơ giữa mười hai ngôn ngữ được ghim. **Lớp 2** là chứng chỉ: chứng chỉ bản ngữ, chứng chỉ dịch giả theo từng cặp ngôn ngữ có thứ tự, chứng chỉ người đánh giá và chứng chỉ kiểm duyệt đơn ngữ. **Lớp 3** là ngôn ngữ tác phẩm: ngôn ngữ gốc do tác giả khai báo và ngôn ngữ đích của mỗi bản dịch. Thay đổi một lớp không bao giờ làm thay đổi các lớp khác.

Chất lượng được tạo ra bởi những người đã chứng minh năng lực ngôn ngữ và đang có tiền thật đặt cược. Dịch giả vượt qua chứng chỉ có hướng, sau đó tham gia một phiên đánh giá ẩn danh kéo dài mười ngày có cọc. Người đánh giá phải có chứng chỉ bản ngữ trước khi được thi chứng chỉ người đánh giá. Kiểm duyệt viên vượt qua bài thi mười hai câu, giữ chứng chỉ ở đúng một ngôn ngữ, và được xếp bậc theo độ chính xác và đúng hạn của các ca đã làm. Tác giả không thể kiểm duyệt, đánh giá hay stake tác phẩm của chính mình, và dịch giả đã ký hợp đồng của một tác phẩm cũng không thể kiểm duyệt hay stake tác phẩm đó.

INKBAY phát hành trước hết dưới dạng một client Godot hoàn chỉnh mô phỏng toàn bộ bộ quy tắc trên số dư giả lập, sau đó là dịch vụ hosted với cổng thanh toán Pi thật, sổ cái ghi kép đã kiểm toán và hệ thống kiểm duyệt minh bạch. Sách trắng mô tả cả hai: quy tắc giống hệt nhau, chỉ khác quyền nắm giữ Pi.

---

## 1. Nguyên tắc thiết kế

Tám quy tắc ràng buộc mọi quyết định sản phẩm. Chúng được liệt kê ở đây vì mỗi phần sau đều là hệ quả của chúng.

1. **Hai định dạng, không âm thanh.** Chỉ tồn tại `NOVEL` và `COMIC`. Mọi dữ liệu tải lên chứa khóa âm thanh đều bị trình kiểm hợp lệ nội dung từ chối. Âm thanh không phải một tính năng bị tắt; nó nằm ngoài sản phẩm.
2. **Một tỷ giá, một chiều phát hành.** 100 INK luôn là 1 Pi. INK chỉ được phát hành chống lại một khoản Pi nạp đã xác nhận và chỉ bị đốt khi rút. Không có đường phát hành thứ hai.
3. **Không thưởng tự sinh.** Khuyến mãi, chứng chỉ, bài thi, giới thiệu, stake và kiểm duyệt không bao giờ tạo ra INK. Chúng phân phối lại INK đã tồn tại, hoặc không trả gì cả.
4. **Tiền là sổ cái, không phải một cột số.** Mọi thay đổi số dư là một giao dịch ghi kép cân bằng với khóa chống trùng. Không có nhánh mã nào thực hiện `balance = balance + x`.
5. **Niềm tin có cọc.** Bất cứ điều gì có thể gây hại cho người khác — xuất bản, dịch, tố cáo, bỏ phiếu, khiếu nại — đều cần một khoản cọc có thể hoàn hoặc mất. Đánh giá miễn phí thì không có gì được kiểm chứng.
6. **Con người quyết định, tiền lọc, năng lực mở cổng.** Tự động hóa chuẩn bị hồ sơ, ẩn danh hóa danh tính và giám sát thời hạn; một vụ không bao giờ được mở nếu chưa đủ kiểm duyệt viên đạt chứng chỉ để xét xử; những người có chứng chỉ ngôn ngữ và có tiền đặt cược mới là người chốt kết luận.
7. **Ngôn ngữ là trạng thái riêng biệt.** Ngôn ngữ giao diện, ngôn ngữ chứng chỉ và ngôn ngữ tác phẩm là ba thứ khác nhau và không bao giờ gộp về một cài đặt.
8. **Hằng số công khai.** Mọi tỷ giá, mức cọc, thời hạn và ngưỡng trong tài liệu này là hằng số sản phẩm, hiển thị ngay tại nơi nó áp dụng trong giao diện. Thay đổi một hằng số là một sự kiện quản trị có phiên bản, không phải một chỉnh sửa âm thầm.

---

## 2. Tổng quan sản phẩm

INKBAY có năm nhóm người tham gia, và một tài khoản có thể giữ nhiều vai trò.

- **Độc giả** khám phá tác phẩm, đọc chương miễn phí, mở khóa chương trả phí bằng INK, tip cho tác giả, theo dõi truyện, tố cáo bản gốc (cọc 20 INK) và báo lỗi bản dịch (không cọc), đồng thời stake INK vào tác phẩm họ tin tưởng.
- **Tác giả** xuất bản tác phẩm `NOVEL` hoặc `COMIC`, đặt giá mở khóa mỗi chương, giữ cọc 1.000 INK cho mỗi tác phẩm, tuyển dịch giả, quản lý các bản dịch của tác phẩm mình, và được khiếu nại một lần mỗi vụ khi vi phạm bị xác nhận.
- **Dịch giả** giữ chứng chỉ dịch giả có hướng, ứng tuyển vào tin tuyển dụng bằng cọc 200 INK, tham gia các phiên đánh giá ẩn danh có trả cọc, ký hợp đồng chia doanh thu và giao chương dịch. Dịch giả cũng có thể bị tố cáo về chất lượng bản dịch và có cửa sổ 72 giờ để Chấp nhận hoặc Khiếu nại.
- **Người đánh giá** giữ chứng chỉ bản ngữ cộng chứng chỉ người đánh giá, chấm bản dịch của ứng viên trong các phiên ẩn dài 10 ngày với cọc 2 INK mỗi lượt.
- **Kiểm duyệt viên** giữ chứng chỉ kiểm duyệt đơn ngữ, bỏ phiếu trong hội đồng mù với cọc 5 INK mỗi vụ, làm ca 24 giờ, và được thăng hoặc giáng bậc theo độ chính xác và đúng hạn của lịch sử quyết định.

Vòng lặp cốt lõi là: tác giả xuất bản tác phẩm và đặt cọc 1.000 INK; độc giả đọc chương miễn phí và mở khóa chương trả phí; doanh thu mở khóa bị khóa 90 ngày rồi giải phóng cho phía sáng tạo; một ngôn ngữ khác có thể tuyển dịch giả, và độc giả ngôn ngữ đó mở khóa bản dịch theo cùng luật; tố cáo, khiếu nại và rà soát chất lượng có thể xen ngang vào bất cứ đâu, và tiền chỉ dịch chuyển theo các luồng mô tả trong tài liệu này.

Không có gì trong INKBAY được định giá bằng đồng tiền thứ hai. Không có tiền tệ cao cấp, không điểm thưởng, không kim cương, không tín dụng riêng cho nhà sáng tạo. Một đơn vị hạch toán, một tỷ giá.

---

## 3. Kiến trúc sản phẩm

### 3.1 Mô hình nội dung

**Tác phẩm** là đối tượng cấp cao nhất. Nó mang tiêu đề, ảnh bìa tỷ lệ 2:3, thể loại, định dạng nội dung (`NOVEL` hoặc `COMIC`), ngôn ngữ gốc, mô tả và trạng thái xuất bản.

Bên dưới tác phẩm là các **chương**. Chương `NOVEL` là một chuỗi có thứ tự các khối văn bản; chương `COMIC` là một chuỗi có thứ tự các trang hình ảnh kèm chữ phủ tùy chọn. Cả hai dùng chung luật thương mại: mỗi chương có giá mở khóa bằng INK, số không nghĩa là miễn phí, và chương có thể bị khóa, đã mở khóa hoặc đã gỡ.

**Bản dịch** là tác phẩm phái sinh. Nó tham chiếu tác phẩm nguồn, khai đúng một ngôn ngữ đích, và sở hữu danh sách chương, giá mở khóa và quyền đọc riêng. Độc giả đã mở khóa bản tiếng Việt không sở hữu bản tiếng Nhật; mỗi ấn bản là một giao dịch mua riêng.

Quyền đọc (entitlement) là nguồn sự thật duy nhất cho việc đọc. Ngoài việc kiểm tra entitlement và giá chương, không có cờ "chương này miễn phí phải không" nào được tham chiếu lúc đọc. Nội dung được phân phối từng trang qua liên ký có hạn ngắn ràng buộc với tài khoản và phiên đọc, và mọi lần phân phối đều được ghi nhật ký để lần theo nguồn rò rỉ.

### 3.2 Trải nghiệm độc giả

Màn hình dành cho độc giả gồm năm khu vực.

**Khám phá** hiển thị số dư khả dụng, chuông thông báo với huy hiệu chưa đọc, tìm kiếm, chip định dạng (`Tất cả`, `NOVEL`, `COMIC`), chip thể loại, chip ngôn ngữ, khối `Top Stake` và khối `Đọc nhiều`. Thẻ truyện hiển thị tiêu đề, tác giả, ngôn ngữ, định dạng, khoảng giá và tín hiệu đọc. Chuông liệt kê các thông báo có thể hành động, đánh dấu đã đọc và đưa mỗi thông báo tới đúng màn hình của nó; từng mục có thể xóa riêng.

**Tủ sách** giữ các tác phẩm đã lưu và đang đọc, là nơi hiển thị các xác nhận mở khóa và xác nhận stake.

**Trang truyện** trình bày bìa, mô tả, danh sách chương, giá mở khóa mỗi chương, lưu/theo dõi, `Ứng tuyển dịch`, `Mở khóa`, `Stake`, `Tố cáo` và, với ấn bản dịch, `Báo lỗi bản dịch`.

** Trình đọc** hiển thị chương, điều hướng chương, controls cỡ chữ `A−` và `A+`, và một hàng thao tác dưới điều hướng chương: `Mở khóa ngay · x INK`, `Nạp INK`, `Tip`, `Stake`, `Tố cáo`, và `Bôi đen & báo lỗi bản dịch`. Chống sao chép và watermark theo phiên luôn bật.

**Ví** được mô tả ở mục 3.7.

Chương miễn phí đọc được không cần số dư. Chương bị khóa hiển thị giá và hoặc mở ngay khi số dư đủ, hoặc gợi ý nạp khi không đủ. Tiến độ đọc, cỡ chữ, giãn dòng, nền và chế độ lật trang được lưu theo tài khoản và đồng bộ giữa các thiết bị.

### 3.3 Xưởng tác giả

Xưởng tác giả có bốn tab: **Tổng quan**, **Tác phẩm**, **Dịch thuật** và **NFT**. Tab không có huy hiệu số; các bộ đếm nằm trong từng tab.

Tạo tác phẩm thu thập định dạng, thể loại, ảnh bìa 2:3, ngôn ngữ gốc, mô tả và nội dung, rồi xuất bản bằng một thao tác duy nhất: `Xuất bản & khóa 1.000 INK (90 ngày)`. Khoản cọc lấy từ số dư khả dụng của tác giả; đó không phải phí và được hoàn toàn bộ sau 90 ngày sạch.

Sửa tác phẩm bao gồm siêu dữ liệu, chọn chương, giá mở khóa và ngôn ngữ gốc. Ngôn ngữ gốc bị khóa sau xuất bản vì chứng chỉ, bản dịch và chia doanh thu đều móc theo nó.

Viết chương hỗ trợ bản nháp sống sót qua điều hướng, đếm chữ, hẹn giờ xuất bản và nộp bài. Mọi chương đi qua trình kiểm hợp lệ nội dung, vốn từ chối khóa âm thanh, thân rỗng, trang truyện sai định dạng và dữ liệu cấm.

tab Dịch thuật liệt kê các tin tuyển dụng do chính tài khoản này tạo, có bộ lọc theo tác phẩm, và mở danh sách ứng viên, báo cáo đánh giá cùng hai thao tác hợp đồng mô tả ở mục 3.4.

### 3.4 Chợ dịch thuật

Tác giả mở một tin tuyển dụng cho một tác phẩm của mình. Tin khai báo tác phẩm, ngôn ngữ nguồn đọc từ tác phẩm, ngôn ngữ đích, chương dùng làm bài thử, giá mở khóa dự kiến, và tỷ lệ doanh thu mời cho dịch giả theo bước 1 điểm từ 10% đến 80%. Mức 10% của nền tảng là cố định và không nằm trong thương lượng.

Tỷ lệ chia có thể sửa khi chưa chính thức chọn dịch giả. Sau khi chọn, tỷ lệ bị khóa cho ấn bản ngôn ngữ đó.

Dịch giả ứng tuyển bằng cách nộp chương thử kèm **cọc 200 INK**. Điều kiện cần là chứng chỉ dịch giả `ACTIVE` cho đúng cặp có thứ tự, và tác giả của tác phẩm không được ứng tuyển dịch chính nó. Ứng viên chờ trong hàng đợi **30 ngày**; rời hàng đợi hoặc để hết hạn hoàn lại đủ 200 INK. Quyền rút trước khi phiên mở luôn tồn tại.

Khi tác giả mở phiên đánh giá, 200 INK của ứng viên trở thành nền của quỹ phiên mô tả ở mục 6.3. Tác giả thấy, theo từng ứng viên: điểm trung vị tổng hợp, kết luận đồng thuận (`Đạt`, `Cần sửa`, `Không đạt`), số lượt đánh giá hợp lệ và kết quả bài mẫu — **không** thấy văn bản nhận xét bằng bản ngữ của người đánh giá, vì theo định nghĩa tác giả không đọc được ngôn ngữ đó. Tác giả sau đó chọn dịch giả, người bị ràng buộc trên đúng 200 INK đã giữ; không thu thêm khoản nào khi chọn.

Chọn dịch giả cam kết đúng 200 INK đã giữ; tác giả không trả thêm gì. Ứng viên đã chờ quá 30 ngày để lại dấu nhắc trên tác phẩm để tác giả mở tin tuyển dụng mới.

Sau khi ký, tác giả có thể **nhắc nhở** dịch giả — bản nhắc được đưa vào tab trách nhiệm của dịch giả — hoặc **chấm dứt hợp đồng**. Nếu một báo cáo chất lượng thứ hai trên cùng bản dịch bị xác nhận, chỉ còn lựa chọn chấm dứt.

Mở bán một bản dịch yêu cầu hợp đồng active kèm tỷ lệ chia đã công bố. Chương dịch của ấn bản chưa có hợp đồng và chưa có tỷ lệ chia bị chặn mở khóa với trạng thái `split_unset`. INKBAY không bao giờ tự đặt tỷ lệ 60/30 mặc định.

### 3.5 Trung tâm đánh giá (xét tuyển dịch)

Trung tâm đánh giá chấm bản dịch ứng viên cho các tin tuyển dụng. Quyền vào yêu cầu chứng chỉ người đánh giá cho ngôn ngữ được chấm, mà bản thân nó đòi chứng chỉ bản ngữ active cho cùng ngôn ngữ.

Một phiên chạy **10 ngày**. Danh tính ứng viên được ẩn hoàn toàn với người đánh giá. Mỗi người đánh giá cọc **2 INK** để ngồi vào phiên, và mọi bài đánh giá nộp lên phải chấm đủ bốn tiêu chí — **độ sát nghĩa, sự tự nhiên, xưng hô & sắc thái, không dịch máy** — trên thang 1–5, đưa kết luận nhất quán với điểm trung vị của phiên, và kèm nhận dài tối thiểu 20 ký tự. Bài lệch quá 1.25 điểm so với trung vị đồng thuận bị loại. Bài bỏ, cẩu thả (chưa xác thực, trust score dưới 70) hoặc không hợp tác mất 2 INK vào quỹ chung.

Quỹ phiên là **200 INK (cọc ứng tuyển của ứng viên) cộng 2 INK cho mỗi ghế đã ngồi**, phân phối cho các bài hợp lệ và khớp đồng thuận theo trọng số bậc người đánh giá: Tầng 1 ở 1.000‰ và Tầng 2 ở 1.500‰. Tầng 2 đòi trust score tối thiểu 90. Phần chia làm tròn xuống tới cent; phần dư ghi vào quỹ dư đối soát (`RCN-RV-*`). Tiền không bao giờ được in: phiên không có bài hợp lệ nào trả lại mọi cọc và hoàn cho ứng viên.

Quyết định của tác giả — tuyển, sửa hay từ chối — dựa trên báo cáo tổng hợp; nhận xét chi tiết ở lại trong Trung tâm.

### 3.6 Trung tâm tố cáo

Trung tâm tố cáo vận hành hai luồng riêng biệt: **tố cáo bản gốc** và **tố cáo bản dịch**.

**Tố cáo bản gốc.** Biểu mẫu tố cáo đưa ra bốn nhóm lý do lấy theo nguồn gốc tác phẩm. Mọi tác phẩm đều có thể bị tố **vi phạm quy chuẩn nội dung**, và khi vụ được xác nhận, cọc của tác giả cấp vốn cho quỹ thưởng. Tác phẩm trình bày là sáng tác gốc thêm lý do **vi phạm bản quyền / sao chép trái phép**; tác phẩm khai nguồn web2 bị phát hiện gian dối thêm lý do **khai man nguồn giả / mạo danh chủ sở hữu Web2**. Lựa chọn thứ tư, **Lý do khác (tự nhập)**, buộc người tố cáo tự viết mô tả vi phạm tối thiểu 8 ký tự. Mọi lý do hợp lệ của cùng một tác phẩm gốc dùng chung một vụ và một cửa sổ gom 30 ngày; mỗi tài khoản chỉ được tính một lượt cho tác phẩm đó, còn lý do, bằng chứng và nội dung tự nhập được lưu riêng theo từng người tố cáo. Nộp đơn tốn **cọc 20 INK**, thu vào lúc hội đồng của vụ ngồi đủ ghế.

**Tố cáo bản dịch.** Độc giả báo một chương dịch cụ thể vì **chất lượng bản dịch** hoặc **Lý do khác (tự nhập)** mà không cần cọc. Các báo cáo của cùng tác phẩm và ngôn ngữ đích gộp thành một vụ dịch bất kể lý do; mỗi tài khoản chỉ được tính một lượt cho bản dịch đó. Vi phạm được xác nhận trong vụ dịch chuyển đến dịch giả trước — người có **72 giờ** để Chấp nhận kết luận hoặc Khiếu nại để hội đồng xét lại — rồi mới đến tác giả, với hai lựa chọn: nhắc nhở lưu hồ sơ, hoặc chấm dứt hợp đồng.

**Cổng năng lực.** Trung tâm tố cáo của một ngôn ngữ chỉ mở khi ngôn ngữ đó có ít nhất **20 kiểm duyệt viên giữ chứng chỉ đơn ngữ ACTIVE**. Các đơn nộp trước mốc đó nằm trong **hàng đợi treo**: không thu cọc, tác phẩm vẫn hiển thị, và không hết hạn. Việc kích hoạt diễn ra tự động — khi có đơn mới, roster thay đổi, chứng chỉ thay đổi hoặc tiến trình định kỳ — và cửa sổ thu thập 30 ngày của mọi đơn trong hàng đợi bắt đầu cùng lúc. Người tố cáo thiếu số dư lúc kích hoạt được ân hạn nạp thêm **14 ngày**; suất vẫn không nộp được bị hủy và không tính vào ngưỡng năm người, không mất tiền vì chưa từng giữ cọc.

**Xử lý vụ.** Năm độc giả phân biệt tố cáo cùng tác phẩm trong 30 ngày sẽ mở một vụ, bất kể họ chọn lý do nào; sau đó vụ do hội đồng mù xét xử (mục 6.5). Kiểm duyệt viên chỉ thấy vụ thuộc ngôn ngữ chứng chỉ của mình, không bao giờ thấy vụ chính mình tố, không bao giờ thấy vụ liên quan tác phẩm hay hợp đồng của mình, và luôn nhìn dưới mã ẩn danh. Kiểm duyệt viên đạt chứng chỉ có thể mở toàn bộ roster đơn của vụ: mọi lượt nộp, bằng chứng, phạm vi và mốc thời gian, từng mục dán nhãn `Ẩn danh #N` — danh tính người tố cáo không bao giờ được hiển thị, kể cả cho kiểm duyệt viên.

Trạng thái được nêu tường minh: `Đang gom tố cáo`, `Treo đơn · chờ mở Trung tâm tố cáo`, `Hội đồng mù · 24h/phiếu`, `Phễu gia hạn 48h · thiếu phiếu`, `Treo vụ · không đủ hội đồng kết luận`, `Đang xét khiếu nại`, `Đã chốt · Vi phạm`, `Đã chốt · Không vi phạm`, `Đã gỡ · thiếu phiếu kiểm duyệt`, `Kiểm duyệt kết luận vi phạm · chờ dịch giả 72h`, `Khiếu nại thắng · không vi phạm`, và các trạng thái sau quyết định của tác giả (`Đã nhắc nhở · giữ hợp đồng`, `Đã chấm dứt hợp đồng`).

Khi chốt **Không vi phạm**, cọc của người tố cáo và cọc của kiểm duyệt viên bỏ phiếu sai bị tịch thu; toàn bộ khoản này được chia cho kiểm duyệt viên bỏ phiếu đúng theo trọng số bậc. Sau khi quyết toán hoàn tất, vụ được gỡ khỏi Trung tâm và danh sách tố cáo của người gửi; hồ sơ ẩn danh vẫn được lưu nội bộ để kiểm toán. Người gửi có thể mở một vụ mới về cùng tác phẩm. Phiếu kiểm duyệt luôn khóa đúng **5 INK**.

### 3.7 Ví

Ví gồm ba phần luôn hiển thị cùng nhau:

1. **Tổng tài sản** — khả dụng cộng đang khóa, với nút ẩn/hiện.
2. **Số dư khả dụng** — INK tiêu được ngay, kèm tương đương Pi và hai thao tác `＋ Nạp INK` và `↗ Rút Pi về ví của tôi`.
3. **Số dư đang khóa** — tổng INK khóa, số mục đang khóa và thao tác `Xem chi tiết`.

INK khóa nằm trong các ô có tên: `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, cọc ứng tuyển dịch (`translator_pool`), ghế đánh giá (`review_stake`) và quỹ phiên (`review_pool`). Mỗi dòng hiển thị nhãn, số tiền, ngày mở khóa và trạng thái.

Nạp tiền nhận số INK, hiển thị quy đổi Pi trước khi xác nhận và chỉ cộng INK khi khoản Pi được xác minh. Rút tiền đổi INK khả dụng sang Pi theo tỷ giá cố định, thu phí mạng **0.01 Pi** và gửi tới ví đã liên kết.

Lịch sử sổ cái có hai bộ lọc: năm nhóm nguồn (tất cả; mở khóa và hoa hồng mời 1%; tip và nạp/rút; cọc, đánh giá và tố cáo; stake và các khoản khóa 90 ngày) và tám trạng thái (tất cả; khả dụng; khóa 90 ngày; chờ nạp đối soát; đã hoàn sau vi phạm; đã thu hồi; hoàn tất; đang stake). Mỗi dòng hiển thị loại giao dịch, số INK kèm dấu, quy đổi Pi, vùng số dư bị ảnh hưởng, mốc thời gian và mã giao dịch. Chạm vào một dòng sẽ giải thích cách tính, nguồn INK thật, mốc 90 ngày hoặc 48 giờ và trạng thái hiện tại. Số tiền làm tròn xuống tới 0.01 INK. Thu nhập của tác giả và dịch ghi thẳng vào số dư khóa 90 ngày và không bao giờ làm giảm số dư khả dụng.

### 3.8 Hồ sơ và cài đặt

Hồ sơ hiển thị danh tính, huy hiệu, chứng chỉ, cài đặt đọc, cài đặt thông báo và chuyển tài khoản. Tên hiển thị là duy nhất toàn nền tảng: đặt tên đã bị dùng sẽ bị từ chối, không phân biệt hoa thường.

Thẻ ngôn ngữ nằm trong Cài đặt. Nó hiển thị ngôn ngữ giao diện hiện tại, tên bản địa, tên tiếng Anh và cho biết đó là bản dịch đầy đủ hay dịch AI, kèm nút `Chọn ngôn ngữ`.

**Cài đặt ngôn ngữ và sách trắng là hai khối tách biệt.** Ngay dưới `Chứng chỉ của tôi` là khối `Giới thiệu về nền tảng`, nằm phía trên Cài đặt, chứa nút `Sách trắng`; nó không thuộc thẻ ngôn ngữ. Nút mở tài liệu này bằng ngôn ngữ giao diện hiện hành, kèm lưu ý rằng bản tiếng Anh là bản gốc. Nút hiện diện ở cả mười hai ngôn ngữ được ghim và bản thân nó không bao giờ đổi ngôn ngữ giao diện.

Cài đặt đọc gồm nền mặc định (sáng, sepia, tối), cỡ chữ, giãn dòng, chế độ đọc (cuộn dọc hoặc lật trang) và ghi chú chống sao chép. Thông báo do một **công tắc tổng** duy nhất điều khiển (`Bật thông báo`, mặc định bật); khi bật, chuông ở Khám phá gom các bản chương mới, mốc của tác giả, kết quả tố cáo và khiếu nại, cùng biến động số dư INK, với huy hiệu chưa đọc (trần `9+`) và thao tác đọc/xóa từng mục. Liên kết mã mời là thao tác một lần: sau khi liên kết, ô nhập và các lối tắt hoa hồng bị gỡ khỏi Hồ sơ.

### 3.9 Kiến trúc hệ thống

INKBAY gồm sáu dịch vụ với trách nhiệm hẹp.

- **Client.** Một ứng dụng Godot 4.5 (phát hành trong Summer Engine) cung cấp mọi màn hình ở trên, cộng đọc offline các chương đã mở khóa. Client không bao giờ tự quyết định một số dư; nó hiển thị trạng thái server.
- **API danh mục và nội dung.** Phục vụ tác phẩm, siêu dữ liệu chương, entitlement và trang chương. Thân chương nằm trong object storage sau CDN; API phát URL ký có hạn ngắn ràng buộc tài khoản và phiên.
- **Dịch vụ sổ cái.** Sổ cái ghi kép chỉ thêm. Mọi thao tác là một giao dịch kèm khóa chống trùng, và tổng các bút luôn bằng không. Không có endpoint nào ghi thẳng vào số dư.
- **Cổng Pi.** Tạo mã tham chiếu nạp theo tài khoản, xác minh Pi gửi đến khớp mã, cộng INK theo 100 INK mỗi Pi, xếp hàng rút, trừ phí 0.01 Pi và ghi lại mã giao dịch on-chain.
- **Dịch vụ rà soát.** Chợ dịch thuật, Trung tâm đánh giá và Trung tâm tố cáo, mỗi hệ thống có cọc, thời hạn, quy tắc ẩn danh và nhật ký kiểm toán riêng.
- **Workers.** Tiến trình định kỳ giải phóng doanh thu 90 ngày, giải phóng cọc truyện, mở và quyết các phiên đánh giá 10 ngày, chạy ca hội đồng 24 giờ và phễu bỏ phiếu 48 giờ, đóng cửa sổ khiếu nại 72 giờ, kích hoạt hàng đợi treo khi một ngôn ngữ đủ nhân sự, xử lý nợ đối soát và gửi thông báo.

Trong bản demo phát hành, client chạy trên store giả lập với đúng bộ quy tắc; số dư demo và sự kiện on-chain không bao giờ liên quan tiền thật. Bản hosted thay store giả lập bằng các dịch vụ trên mà không đổi bất kỳ quy tắc nào trong tài liệu này.

---

## 4. Ba lớp ngôn ngữ

Ngôn ngữ là nguồn nhầm lẫn phổ biến nhất trong một chợ dịch thuật, nên INKBAY tách thành ba lớp không bao giờ ghi đè nhau.

### 4.1 Lớp 1 — Ngôn ngữ giao diện

Ngôn ngữ giao diện là thuộc tính của người đọc, không phải của nội dung. Nó lưu dưới khóa `app_language`, mặc định `en`, và đổi ngay khi người đọc chọn ngôn ngữ khác trong Hồ sơ.

Mười hai ngôn ngữ được ghim và dịch đầy đủ: tiếng Anh, tiếng Việt, tiếng Trung, tiếng Nhật, tiếng Hàn, tiếng Tây Ban Nha, tiếng Pháp, tiếng Đức, tiếng Bồ Đào Nha, tiếng Nga, tiếng Indonesia và tiếng Thái. Mọi ngôn ngữ khác trong danh mục thế giới dùng bản dịch AI, kèm cảnh báo tường minh rằng thuật ngữ có thể khác bản tiếng Anh, một chạm để quay về tiếng Anh, và fallback từng khóa sang tiếng Anh khi thiếu chuỗi.

Ngôn ngữ giao diện thay đổi điều hướng, nút bấm, giải thích, chủ đề trợ giúp và chính sách trắng này. Nó không thay đổi gì về ngôn ngữ bản ngữ, chứng chỉ, các cặp ngôn ngữ được phép dịch, hay ngôn ngữ của bất kỳ tác phẩm nào.

### 4.2 Lớp 2 — Ngôn ngữ chứng chỉ

Chứng chỉ là một tập các tín chỉ độc lập, có hướng. Mọi bài thi đều miễn phí, không trả INK, và sau khi trượt thì chờ một khoảng nguội chứ không trả phí.

**Chứng chỉ ngôn ngữ bản ngữ.** Chứng minh một tài khoản đọc viết một ngôn ngữ như người bản ngữ. Mười hai câu chia ba nhóm trọng số, đậu từ 80 điểm, thời gian tối thiểu 90 giây, khoảng nguội thi lại 72 giờ. Đậu bài mở khóa bài thi người đánh giá và huy hiệu người đánh giá bản ngữ cho ngôn ngữ đó.

**Chứng chỉ dịch giả.** Cấp theo từng cặp ngôn ngữ có thứ tự — Trung sang Việt là chứng chỉ khác với Việt sang Trung. Mười ba câu chia ba nhóm (`NOVEL` ×5, `COMIC` ×5, quy tắc ×3) trọng số 35/35/30, đậu từ 80, kèm các nhóm câu hỏi chí mạng (sai hướng, danh tính, xung đột lợi ích, in tiền) khiến lần thi thất bại bất kể tổng điểm. Trạng thái gồm `NOT_STARTED`, `PENDING_REVIEW` và `ACTIVE`; một lượt đang chờ duyệt chặn thi lại.

**Chứng chỉ người đánh giá.** Trước tiên đòi chứng chỉ ngôn ngữ bản ngữ active cho cùng ngôn ngữ. Mười hai câu chia ba nhóm trọng số 30/40/30 — quy tắc chấm, thực hành cho điểm, kết luận tình huống — đậu từ 80, tối thiểu 90 giây, nguội 72 giờ. Nó mở Trung tâm đánh giá cho đúng ngôn ngữ đó.

**Chứng chỉ kiểm duyệt.** Mười hai câu chia ba khối — quy tắc và thời hạn tố cáo (×5, 35%), cọc và quỹ 20/80 (×5, 35%), chấm rubric cấu trúc trên hồ sơ vụ (×2, 30%) — trong giới hạn 45 phút, đậu từ 80 với các câu chí mạng được tôn trọng, tối thiểu 90 giây, nguội 72 giờ. **Chứng chỉ kiểm duyệt bao phủ đúng một ngôn ngữ**, và ngôn ngữ đó là ngôn ngữ duy nhất mà người giữ chứng chỉ được phép thấy hoặc bỏ phiếu vụ án. Trạng thái gồm `NONE`, `ACTIVE` và `PENDING_REVIEW`, kèm khả năng bị treo theo quy tắc bậc.

Không chứng chỉ nào được mua bằng INK, và việc đậu không bao giờ trả INK. Chứng chỉ cổng trách nhiệm; chúng không phải phần thưởng. Số chứng chỉ kiểm duyệt ACTIVE của một ngôn ngữ cũng chính là nhân sự quyết định Trung tâm tố cáo của ngôn ngữ đó có được mở hay không (mục 3.6).

### 4.3 Lớp 3 — Ngôn ngữ tác phẩm

Mỗi tác phẩm khai báo một **ngôn ngữ gốc** khi tạo. Giá trị đó bất biến sau xuất bản vì giá chương, hợp đồng dịch, chứng chỉ và chia doanh thu đều phụ thuộc vào nó.

Mỗi bản dịch khai đúng một **ngôn ngữ đích** và trở thành ấn bản riêng với chương riêng và entitlement riêng. Một tác phẩm do đó có một ấn bản gốc và không hoặc nhiều ấn bản dịch, và độc giả chọn đọc ấn bản nào.

Giao diện đọc hiển thị ngôn ngữ ấn bản trên trang truyện và trong trình đọc, và các bộ lọc ở Khám phá chạy trên ngôn ngữ ấn bản, không phải ngôn ngữ giao diện.

### 4.4 Các quy tắc giữ ba lớp tách biệt

- Đổi ngôn ngữ giao diện không bao giờ đổi ngôn ngữ bản ngữ, một chứng chỉ, một cặp dịch hay ngôn ngữ của tác phẩm.
- Chứng chỉ bản ngữ cho ngôn ngữ X không cho phép dịch từ X hay sang X; chỉ đúng cặp có thứ tự mới cho phép.
- Chứng chỉ dịch giả không cho phép đánh giá; chứng chỉ bản ngữ cộng chứng chỉ người đánh giá mới cho phép.
- Chứng chỉ người đánh giá không cho phép kiểm duyệt; chứng chỉ kiểm duyệt mới cho phép.
- Chứng chỉ kiểm duyệt không bao giờ cấp quyền xem vụ ở ngôn ngữ khác ngôn ngữ của chính nó, và chứng chỉ cặp ngôn ngữ không bao giờ tính vào nhân sự mở cổng.
- Ngôn ngữ gốc của tác phẩm không sửa được sau xuất bản, và ngôn ngữ đích của bản dịch không sửa được sau lượt mở khóa trả phí đầu tiên.
- Bản dịch không được mở bán khi chưa có hợp đồng active kèm tỷ lệ chia công khai.

### 4.5 Mười hai ngôn ngữ được ghim

| Mã | Ngôn ngữ | Lớp 1 | Lớp 2 | Lớp 3 |
|---|---|---|---|---|
| `en` | Tiếng Anh | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `vi` | Tiếng Việt | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `zh` | Tiếng Trung | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `ja` | Tiếng Nhật | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `ko` | Tiếng Hàn | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `es` | Tiếng Tây Ban Nha | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `fr` | Tiếng Pháp | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `de` | Tiếng Đức | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `pt` | Tiếng Bồ Đào Nha | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `ru` | Tiếng Nga | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `id` | Tiếng Indonesia | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |
| `th` | Tiếng Thái | Bản dịch giao diện đầy đủ | Thi bản ngữ, dịch giả, người đánh giá và kiểm duyệt | Ngôn ngữ gốc và đích hợp lệ |

---

## 5. Kinh tế: 100 INK = 1 Pi

### 5.1 Một đơn vị, một tỷ giá

INK là đơn vị hạch toán bên trong INKBAY. Giá của nó chỉ có một, cố định: **100 INK = 1 Pi**, cả hai chiều, không chênh lệch, không tỷ giá trôi nổi. Mọi màn hình hiển thị INK đều hiển thị tương đương Pi theo tỷ giá đó, nên độc giả luôn biết một chương tốn bao nhiêu Pi.

Không có đồng tiền thứ hai. Không tín dụng cao cấp, không token nền tảng, không token quản trị, không điểm để đổi sang INK sau này. Một đơn vị duy nhất giữ cho giá cả dễ đọc và sổ cái dễ kiểm toán.

### 5.2 Phát hành và hủy

INK có đúng hai thao tác tiền tệ.

**Phát hành khi nạp.** Người đọc gửi Pi tới địa chỉ thanh toán kèm mã tham chiếu tài khoản. Khi giao dịch Pi được xác nhận, cổng ghi khoản thu Pi vào sổ dự trữ, cộng 100 INK mỗi Pi vào số dư khả dụng của người đọc và giữ lượng Pi nhận được trong kho thanh toán.

**Đốt khi rút.** Người đọc yêu cầu rút INK khả dụng. Sổ cái ghi nợ số dư người đọc và có tài khoản clearing rút, cổng gửi Pi theo 100 INK mỗi Pi trừ **phí mạng 0.01 Pi**, và INK bị hủy khi chuyển khoản hoàn tất. Phí được ghi bằng Pi, không bao giờ bằng INK vừa tạo.

Ví dụ: một người đọc nạp 5 Pi và nhận 500 INK. Sau đó người đó rút 500 INK và nhận 4.99 Pi sau phí 0.01 Pi. 500 INK kia không còn tồn tại.

Không quy trình nào khác tạo INK. Không chứng chỉ, không giới thiệu, không stake, không thưởng kiểm duyệt, không khuyến mãi, không hoàn tiền, không bồi thường. Mọi thứ trả cho một người tham gia đều dịch chuyển INK đã có trên sổ cái.

### 5.3 Sổ cái và làm tròn

Sổ cái ghi kép và chỉ thêm. Mỗi giao dịch có khóa chống trùng, một loại giao dịch, mốc thời gian và tập bút có tổng bằng không. Gửi lại cùng khóa không bao giờ tạo giao dịch thứ hai. Không có nhánh mã nào cập nhật trực tiếp một số dư đã lưu.

Toàn bộ số học tiền tệ dùng số cố định hai chữ thập phân. Phép chia làm tròn xuống tới **0.01 INK** ở cấp quỹ và ở từng phần chia. Phần dư không bao giờ bị bỏ và không bao giờ trả cho nền tảng: nó được ghi vào tài khoản **Quỹ dư đối soát** với mã vụ dạng `RCN-<vụ>` (phiên đánh giá dùng `RCN-RV-*`). Mọi phép chia do đó thỏa `tổng(phần chia) + quỹ dư = quỹ`, và mọi bảng chia đều báo `balanced = true`.

Ba hệ quả theo sau. Thứ nhất, không người tham gia nào nhận nhiều hơn số quỹ hiện có. Thứ hai, tổng mọi số dư cộng mọi quỹ cộng mọi tài khoản quỹ dư là hằng số giữa các lần nạp và rút. Thứ ba, mọi chênh lệch làm tròn đều hiện hình, có tên và kiểm toán được, thay vì biến mất.

### 5.4 Phân bổ doanh thu: 90% / 1% / 9%

Mọi lượt mở khóa chương trả phí đều chia theo cùng một luật.

| Người nhận | Tỷ lệ giá mở khóa | Ghi chú |
|---|---|---|
| Phía sáng tạo (tác giả, và dịch giả nếu là ấn bản dịch) | **90%** | Tác phẩm gốc: tác giả nhận trọn 90%. Bản dịch: tác giả và dịch giả chia 90% theo hợp đồng đã công bố. |
| Chương trình mã mời | **1%** | Chỉ trả khi người mua được mời và lượt mở là mở khóa chương trả phí. Trích từ phí nền tảng. |
| Vận hành nền tảng | **9%** | Hạ tầng, thanh toán Pi, vận hành rà soát, hỗ trợ và dự phòng. |

Phí gộp của nền tảng là **10%**. Hoa hồng mời 1% lấy từ chính 10% đó, nên phép chia luôn là 90 / 1 / 9 chứ không bao giờ là 90 / 1 / 10. Khi không có người mời, nền tảng nhận trọn 10%; phía sáng tạo vẫn nhận 90%.

Phân bổ áp dụng theo từng lượt mở khóa, không theo tháng, không theo bậc tác giả và không theo chiến dịch. Thay đổi các tỷ lệ phần trăm này là một thay đổi có phiên bản của chính sách trắng và của các loại giao dịch trên sổ cái.

### 5.5 Tỷ lệ chia bản dịch

Ấn bản dịch chịu cùng mức phí nền tảng 10% và cùng 90% phía sáng tạo. 90% sáng tạo chia theo hợp đồng tác giả công bố trong tin tuyển dụng.

| Phần dịch giả | Phần tác giả | Vận hành nền tảng | Chương trình mã mời | Tổng phía sáng tạo |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

Phí gộp của nền tảng luôn là 10%: 9% vận hành cộng 1% hoa hồng mời. Khi người mua không được ai mời, nền tảng giữ trọn 10% và phía sáng tạo vẫn nhận 90%.

Phần dịch giả chọn theo bước 1 điểm trong khoảng 10% đến 80%. Nó sửa được tới khi dịch giả chính thức được chọn, và khóa từ đó. Nếu ấn bản chưa có hợp đồng hoặc chưa công bố tỷ lệ chia, việc mở khóa bị chặn với `split_unset`; không có mặc định ngầm.

Việc làm tròn xuống theo từng phần áp dụng cho dịch giả, phần vận hành nền tảng và hoa hồng mời, còn tác giả nhận phần còn lại để mọi phần cộng khít giá chương. Đây là lý do số tiền của tác giả có thể cao hơn một cent so với phép tính tỷ lệ thô thiển.

### 5.6 Tip

Tip trả từ INK khả dụng và ghi **đủ 100% vào số dư khả dụng của người nhận**. Không phí nền tảng, không hoa hồng mời, không khóa 90 ngày, và không nghĩa vụ hoàn trả nếu tác phẩm sau đó bị kết luận vi phạm. Tip là chuyển nhượng INK đã có trực tiếp giữa độc giả và phía sáng tạo, ghi thành một giao dịch sổ cái.

### 5.7 Khóa doanh thu 90 ngày

Doanh thu mở khóa được ghi vào **số dư khóa 90 ngày**, không vào số dư khả dụng. Thời hạn khóa tồn tại vì một lý do: một vi phạm phát hiện trong cửa sổ khóa có thể đảo ngược mà không phải đuổi theo tiền tác giả đã rút.

Sau 90 ngày không có vi phạm được xác nhận, doanh thu giải phóng toàn bộ sang số dư khả dụng. Doanh thu đang khóa vẫn là tiền của tác giả; nó hiện trong tổng tài sản, thấy được trên sổ cái, nhưng không tiêu, không stake, không rút được tới khi giải phóng.

Việc khóa áp theo từng mục doanh thu, không theo tài khoản. Mỗi lượt mở khóa chương tạo một mục có ngày riêng, nên việc giải phóng diễn ra liên tục chứ không thành một sự kiện thường niên.

### 5.8 Chương trình mã mời

Một tài khoản có thể chia sẻ mã mời. Khi người được mở khóa một chương trả phí bằng INK khả dụng, người mời hưởng **1% giá mở khóa đó**, lấy từ phí nền tảng. Hoa hồng được xem xét trong **90 ngày** và bị thu hồi nếu tác phẩm sau đó bị xác nhận vi phạm.

Mỗi tài khoản giữ đúng một mã mời cá nhân: **sáu ký tự**, luôn chứa ít nhất một chữ hoa, một chữ thường và một chữ số, duy nhất toàn nền tảng và phân biệt hoa thường. Xung đột khiến mã được sinh lại trước khi lưu. Việc liên kết thực hiện một lần, trong Hồ sơ, và sau đó ô nhập bị ẩn cùng các lối tắt hoa hồng; một mã không bao giờ tự mời chính nó, và không mã nào tạo INK.

Hoa hồng chỉ áp cho lượt mở khóa chương trả phí. Tip, cọc, stake, phí chứng chỉ (bằng không) và nạp tiền không sinh hoa hồng. Mã mời khóa sau khi đặt, và lịch sử mở khóa của người được mời cùng hoa hồng tích lũy hiển thị trong Ví → Kiếm INK.

### 5.9 Ví dụ tính toán

**Tác phẩm gốc, 50 INK, độc giả được mời.** Tác giả 45.00 INK, nền tảng 4.50 INK, người mời 0.50 INK. Phần tác giả khóa 90 ngày; phần người mời xem xét 90 ngày.

**Tác phẩm dịch, 50 INK, phần dịch giả 30%, độc giả được mời.** Dịch giả 15.00 INK, tác giả 30.00 INK, nền tảng 4.50 INK, người mời 0.50 INK. Tổng nền tảng là 5.00 INK, đúng bằng phí gộp 10%.

**Làm tròn, 10.01 INK, phần dịch giả 33%.** Dịch giả floor(10.01 × 0.33) = 3.30 INK; nền tảng floor(10.01 × 0.10) = 1.00 INK; tác giả 10.01 − 3.30 − 1.00 = 5.71 INK. Phép chia cân bằng và không sinh quỹ dư vì tác giả hấp thụ phần còn lại.

**Nạp và rút.** 5 Pi nạp thành 500 INK. Rút trọn 500 INK trả về 4.99 Pi sau phí 0.01 Pi. Tổng tài sản người đọc về không và 500 INK bị đốt.

### 5.10 INK không phải là gì

INK là đơn vị hạch toán trả trước cho nội dung trên INKBAY. Nó không phải chứng khoán, không phải cổ phần, không phải quyền đòi trên doanh thu nền tảng, không phải token quản trị và không phải sản phẩm đầu tư. Nó không trả lãi, không trả lợi suất staking. Giá trị Pi của nó do sản phẩm ấn định, còn giá trị thị trường của bản thân Pi nằm ngoài tầm kiểm soát của INKBAY. Nắm giữ INK đặt người giữ trước cùng rủi ro như nắm giữ Pi, cộng thêm rủi ro dịch vụ bị gián đoạn, bị hạn chế hoặc bị ngừng ở một tài phán.

INK chỉ di chuyển giữa các tài khoản qua những luồng có tài liệu: mở khóa, tip, cọc, rút, escrow, hoàn tiền, chia quỹ, khiếu nại, quỹ đánh giá và stake. Không có chuyển nhượng tự do giữa người dùng với nhau.

---

## 6. Cọc, kiểm duyệt, đánh giá và thu hồi 90 ngày

### 6.1 Cọc truyện: 1.000 INK trong 90 ngày

Xuất bản một truyện khóa **1.000 INK** từ số dư khả dụng của tác giả trong **90 ngày**. Cọc không phải phí. Nếu không có vi phạm được xác nhận, nó quay về đủ số dư khả dụng khi hết hạn.

Cọc tính theo tác phẩm, không theo tài khoản. Xuất bản tác phẩm thứ hai khóa thêm 1.000 INK nữa. Khoản khóa hiện trong ví dưới mục `story_deposit_90d` với ngày tạo, ngày mở khóa và trạng thái.

Nếu tác phẩm bị xác nhận vi phạm, cọc mất ngay lập tức — kỳ 90 ngày không cần chạy hết — và trở thành quỹ mô tả ở mục 6.6. Nếu tác giả khiếu nại mà thua, cọc khiếu nại 100 INK nhập vào cùng quỹ đó.

### 6.2 Cọc ứng tuyển dịch: 200 INK và hàng đợi 30 ngày

Ứng tuyển dịch một tác phẩm đòi chứng chỉ dịch giả `ACTIVE` cho đúng cặp có thứ tự và cọc **200 INK**. Khoản cọc giữ trong escrow suốt thời gian chờ.

Hàng đợi kéo dài **30 ngày**. Rời hàng đợi hoặc để hết hạn hoàn lại trọn 200 INK (giao diện đánh dấu suất `Hết hạn · đã hoàn 200 INK`). Khi tác giả mở phiên đánh giá, 200 INK trở thành nền quỹ phiên và không hoàn lại cho ứng viên; đó là chi phí để bài dịch của mình được các người đánh giá đạt chứng chỉ chấm.

Chọn dịch giả cam kết đúng 200 INK đã giữ; tác giả không trả thêm gì. Ứng viên chờ quá 30 ngày để lại dấu nhắc trên tác phẩm để tác giả mở tin tuyển dụng mới.

### 6.3 Phiên đánh giá: quỹ (200 + 2N)

Một phiên ngồi tối đa mười hai người đánh giá bản ngữ cho ngôn ngữ bài mẫu; mỗi ghế đã ngồi khóa **2 INK**. Phiên chạy **10 ngày** kể từ khi ngồi đủ ghế. Một bài đánh giá chỉ hợp lệ nếu cả bốn tiêu chí (độ sát nghĩa, sự tự nhiên, xưng hô & sắc thái, không dịch máy) được chấm 1–5, kết luận của người chấm khớp với kết luận hàm chứa bởi trung vị đồng thuận, điểm tổng hợp lệch không quá 1.25 so với trung vị đó, nhận xét dài tối thiểu 20 ký tự, và người chấm đã xác thực với trust score tối thiểu 70 đồng thời hợp tác đầy đủ.

Khi quyết toán, quỹ là **200 + 2N INK** (N ghế đã ngồi) và phân phối cho các bài hợp lệ theo trọng số bậc người đánh giá — **Tầng 1 ở 1.000‰, Tầng 2 ở 1.500‰** (Tầng 2 đòi trust score ≥ 90). Năm người đánh giá Tầng 1 trên nền 200 INK do đó nhận khoảng 40 INK mỗi người. Người chấm có bài bị bỏ hoặc không hợp lệ mất 2 INK vào quỹ; ghế đã ngồi mà không nộp bài cũng mất. Phần chia làm tròn xuống tới cent và phần dư về quỹ dư đối soát `RCN-RV-*`, giữ đúng `đã trả + phần dư = quỹ`.

Tác giả chỉ nhận các số tổng hợp — trung vị theo từng tiêu chí, kết luận đồng thuận, số bài hợp lệ — không bao giờ thấy văn bản nhận xét.

### 6.4 Tố cáo của độc giả: 20 INK, năm người, và cổng nhân sự

Một đơn tố cáo bản gốc của độc giả tốn **cọc 20 INK** và chọn một trong bốn nhóm lý do: vi phạm quy chuẩn nội dung; vi phạm bản quyền / sao chép trái phép (với sáng tác gốc); khai man nguồn giả / mạo danh chủ sở hữu Web2 (với tác phẩm khai nguồn web2); hoặc `Lý do khác`, trong đó người tố cáo tự viết lý do tối thiểu 8 ký tự. Mọi đơn `Lý do khác` trên cùng một tác phẩm gộp thành một vụ chung; văn bản tự nhập được giữ riêng theo từng người trong vụ đó.

Một đơn lẻ không mở vụ. Cả hai cổng sau phải thỏa:

1. **Ngưỡng.** **Năm độc giả phân biệt** phải tố cáo cùng tác phẩm trong **30 ngày** kể từ khi cửa sổ vụ mở. Dưới năm khi cửa sổ đóng, mọi cọc hoàn đủ và vụ hết hạn.
2. **Nhân sự.** Ngôn ngữ của vụ phải có **ít nhất 20 chứng chỉ kiểm duyệt đơn ngữ ACTIVE**. Nếu chưa đủ, vụ nằm trong **hàng đợi treo**: không thu cọc, không áp gì lên tác phẩm, và không có trần thời gian chờ. Khi đủ nhân sự, trung tâm kích hoạt — bởi lượt nộp kế tiếp, roster thay đổi, chứng chỉ thay đổi hoặc một lượt quét định kỳ — cửa sổ của mọi người trong hàng đợi khởi động cùng lúc, và cọc 20 INK khóa khi đó. Người tố cáo thiếu số dư có **14 ngày** để nạp thêm; suất vẫn không đủ tiền bị hủy và gỡ khỏi số đếm năm người.

Qua cả hai cổng, vụ bước vào hội đồng mù.

### 6.5 Hội đồng mù

Một vụ được xét bởi hội đồng chọn ẩn danh từ pool kiểm duyệt viên đạt chứng chỉ của ngôn ngữ vụ — thành phần ghế và danh tính ẩn với người bỏ phiếu — và quy mô theo bậc của pool:

| Quy tắc | Giá trị |
|---|---|
| Số ghế | floor(40% Cấp 1) + floor(30% Cấp 2) + floor(10% Cấp 3) |
| Dự phòng | floor(60% Cấp 1) khi pool chưa có ai Cấp 2 và Cấp 3 |
| Làm tròn | luôn floor nghiêm ngặt — pool mỏng có thể ngồi ít ghế hơn dự kiến, không bao giờ bơm ghế |
| Nguồn ghế | thang thăng hạng kiểm duyệt ở mục 8.5, không phải điểm bài thi chứng chỉ |
| Ca | mỗi ghế phải bỏ phiếu trong **24 giờ** ("Ca của tôi") |
| Ghế trễ | vụ được chuyển người khác, tối đa **3 lần chuyển mỗi vụ** |
| Phép vắng | ghế bỏ lỡ bị treo **7 ngày** mỗi lần vi phạm, cộng dồn trần **30 ngày** |

Một vụ có thể kết luận sớm khi **100% ghế đã ngồi đều bỏ phiếu**; kết luận dự phòng cần ít nhất **2/3 số ghế tham gia** và ít nhất **60% phiếu hợp lệ**. Nếu không, luật phễu áp dụng: **ít nhất 10 phiếu hợp lệ trong 48 giờ**, một lượt **gia hạn 48 giờ** tự động khi thiếu phiếu, giữ nguyên phiếu đã bỏ.

| Kết cục | Luật |
|---|---|
| Kết luận | Tính trọng số trên phiếu hợp lệ: VI PHẠM chỉ khi phiếu vi phạm đạt ≥90%; KHÔNG VI PHẠM chỉ khi phiếu sạch đạt ≥90%. Một phía đạt ngưỡng có thể chốt sớm. |
| Dưới 10 phiếu sau gia hạn | vụ bị gỡ; mọi cọc người tố cáo và mọi cọc kiểm duyệt viên hoàn đủ; không áp gì lên tác phẩm. |
| Hội đồng không kết luận được sau 3 lần chuyển | vụ treo kèm hoàn cọc; có thể tố cáo lại sau 30 ngày. |
| Chưa phía nào đạt 90% | Sau khi L1 đủ quorum, mở đúng một lượt xét độc lập, không thu cọc khiếu nại. |
| Lượt xét độc lập vẫn mơ hồ hoặc thiếu quorum | kết thúc trung lập; hoàn cọc tố cáo và kiểm duyệt, không chia quỹ, không chấm đúng/sai, giữ tác phẩm hoạt động. Chỉ mở vụ mới sau 30 ngày với bằng chứng mới; tự động chỉ phát hiện văn bản trùng sau chuẩn hóa chữ hoa/thường và khoảng trắng. |
| Hòa trọng số | không phá hòa theo cấp bậc; áp dụng lượt xét độc lập và xử lý trung lập nếu vẫn không đạt ngưỡng. |

Kiểm duyệt viên chỉ bỏ phiếu bằng ngôn ngữ chứng chỉ của mình, không bao giờ bỏ phiếu vụ chính mình tố, và luôn dưới mã ẩn danh. Phiếu hợp lệ hoàn lại cọc **5 INK**; phiếu sai phía của một vi phạm đã chốt mất cọc vào quỹ chung.

### 6.6 Chia quỹ vi phạm: 20% / 80%

Khi vi phạm được xác nhận, quỹ là tổng những gì phía thua thực mất:

- cọc truyện **1.000 INK** bị mất (lấy kể cả khi kỳ 90 ngày chưa chạy hết);
- cọc khiếu nại **100 INK**, nếu có khiếu nại và khiếu nại thua;
- **20 INK** từ mỗi người tố cáo có đơn đứng sai phía phán quyết;
- **5 INK** từ mỗi kiểm duyệt viên có phiếu đứng sai phía.

Từ quỹ đó:

- **20%** trả cho các độc giả tố cáo đúng, chia đều; mỗi người còn nhận lại **cọc 20 INK** của chính mình.
- **80%** trả cho các kiểm duyệt viên có phiếu khớp phán quyết, theo trọng số bậc — **Cấp 1 = 1.000‰, Cấp 2 = 1.250‰, Cấp 3 = 1.500‰**; mỗi người còn nhận lại **cọc 5 INK** của chính mình.

Phần chia tính theo cent chẵn với phép chia làm tròn xuống; phần dư ghi vào quỹ dư đối soát kèm mã vụ dạng `RCN-<vụ>`, nên `đã trả + quỹ dư = quỹ` và không phần thưởng nào được in ra. Nếu khiếu nại thắng (`CLEAN`), không đồng nào tiền của tác giả bị lấy: **100%** cọc người tố cáo và tổng cọc phiếu sai chảy về các phiếu đúng với cùng trọng số bậc. Độc giả đã trả tiền cho tác phẩm được hoàn riêng theo mục 6.8 — hoàn đủ trong kỳ khóa 90 ngày, hoàn theo tỷ lệ sau đó; khoản hoàn của họ không trừ vào phần 20% của người tố cáo.

**Ví dụ.** Quỹ = 1.000 + 100 = 1.100 INK. Năm người tố cáo đúng chia 220 INK, tức 44.00 INK mỗi người, cộng cọc 20 INK của mỗi người. Sáu kiểm duyệt viên đúng — ba Cấp 1, hai Cấp 2, một Cấp 3 — chia 880 INK với trọng số 3.000 + 2.500 + 1.500 = 7.000 đơn vị‰. Một đơn vị trọng số là 125.714…, nên Cấp 1 nhận 125.71 INK, Cấp 2 nhận 157.14 INK và Cấp 3 nhận 188.57 INK. Tổng đã phân phối là 879.98 INK và 0.02 INK ghi vào quỹ dư đối soát.

### 6.7 Khiếu nại: 100 INK và 72 giờ

Khi Cấp 1 chấp thuận vi phạm, tác giả nhận toàn bộ hồ sơ vụ và có thể khiếu nại trong **72 giờ** bằng cách cọc **100 INK**. Không khiếu nại trong cửa sổ sẽ xác nhận vi phạm và quyết toán quỹ.

Đơn khiếu nại được chuyển tới một hội đồng chưa bỏ phiếu ở vụ gốc — các rà soát viên bậc cao hơn nếu ngôn ngữ có, nếu không thì một hội đồng rút ngẫu nhiên từ kiểm duyệt viên đạt chứng chỉ đã abstain. Thắng khiếu nại hoàn 100 INK và đảo ngược vi phạm; vụ quyết toán thành `CLEAN` theo mục 6.6. Thua khiếu nại mất 100 INK vào quỹ chia và xác nhận kết luận ban đầu.

Hội đồng khiếu nại của tác giả chỉ được kết luận khi có ít nhất `ceil(2/3 × số ghế ban đầu)` phiếu hợp lệ và phiếu hợp lệ chiếm ít nhất 60% tổng phiếu đã gửi. Nếu hết hạn mà thiếu quorum, luồng khiếu nại hiện hữu vẫn mở và hệ thống tiếp tục phân công lại tối đa 3 suất.

Lượt xét độc lập sau L1 là một luồng riêng: có cùng yêu cầu quorum, nhưng không gia hạn/phân công lại quá lượt đã mở. Một phía chỉ được kết luận nếu đạt ≥90% trọng số; nếu hết hạn mà thiếu quorum hoặc không phía nào đạt ngưỡng, vụ kết thúc trung lập theo bảng trên và mọi cọc liên quan được hoàn.

Tác giả xem được đường chấp thuận hoặc bác và kết luận chung cuộc trong hồ sơ khiếu nại của tác phẩm. Người tố cáo xem được rằng một khiếu nại đã được nộp, giai đoạn chuyển xử lý và kết quả cuối cùng.

Bằng chứng và nội dung khiếu nại chỉ hiển thị cho tác giả, dịch giả liên quan trong vụ bản dịch và kiểm duyệt viên được phép xử lý vụ đó; chi tiết từng đơn chỉ dành cho tác giả và kiểm duyệt viên được phép xử lý. Người khác chỉ xem trạng thái và tiến độ tổng quát.

### 6.8 Thu hồi 90 ngày

Kỳ khóa 90 ngày trên doanh thu mở khóa tồn tại để một vi phạm có thể đảo ngược mà không phải đuổi theo tiền đã rút.

**Vi phạm tìm thấy trong 90 ngày.** Lượt giải phóng bị hủy, phần doanh thu liên quan bị thu hồi, và mọi độc giả đã trả cho ấn bản bị ảnh hưởng được hoàn đúng số INK họ đã trả vào số dư khả dụng, ghi dưới loại `TRANSLATION_CLAWED_BACK`. Số doanh thu còn khóa của tác giả dùng trước; nếu thiếu, thứ tự thu hồi ở mục 6.9 áp dụng.

**Vi phạm tìm thấy sau 90 ngày.** Nội dung gỡ ngay. Các khoản hoàn trả từ số tiền thực thu hồi được cho ấn bản đó, `S`, theo tỷ lệ số tiền từng người đã trả, `Rᵢ`, trên tổng số tiền mọi độc giả của ấn bản đã trả, `T`: `floor(S × Rᵢ / T)`, làm tròn xuống 0.01 INK. Mọi thiếu hụt ghi thành nợ chống lại tài khoản vi phạm với trạng thái `chờ nạp đối soát`, và tự trả khi thu hồi thêm INK từ tài khoản đó. Khoản nợ hiển thị với độc giả bị ảnh hưởng trong khối đối soát của ví.

Không độc giả nào bao giờ được trả bằng INK vừa tạo. Nếu quỹ thu hồi chưa phủ hết mọi khoản hoàn hôm nay, phần còn lại là một nghĩa vụ có tên, có theo dõi, chứ không phải một lời hứa.

### 6.9 Thứ tự thu hồi và nợ đối soát

Khi cần thu cọc 1.000 INK, các khoản hoàn hoặc phạt của một tác giả, INKBAY lấy giá trị theo thứ tự cố định:

1. Số dư khả dụng của tài khoản.
2. Doanh thu còn khóa trong kỳ 90 ngày.
3. Một khoản nợ đối soát ghi chống tài khoản.
4. Quỹ dự phòng vận hành, chỉ cho phần mà ba bước đầu không phủ được.

Nợ đối soát không phải xá nợ và không phải tiền mới: nó là nghĩa vụ tất toán từ thu nhập tương lai. Mỗi bút mang mã vụ, số tiền, lý do và trạng thái. Ví hiển thị tổng chưa trả trong khối `Chờ nạp đối soát`.

### 6.10 Xung đột lợi ích và chống thông đồng

- Tài khoản mang huy hiệu Tác giả hoặc Dịch giả không được kiểm duyệt hay đánh giá vụ việc; bậc hiện có tự động tạm dừng khi vai trò xung đột đang hoạt động.
- Tác giả không được tố cáo, kiểm duyệt, đánh giá hay stake tác phẩm của chính mình.
- Dịch giả đang ký hợp đồng của một tác phẩm không được kiểm duyệt hay stake tác phẩm đó.
- Người tố cáo không được bỏ phiếu vụ chính mình tố.
- Kiểm duyệt viên và người đánh giá chỉ xuất hiện dưới mã ẩn danh; roster đơn tố cáo đầy đủ chỉ hiện với kiểm duyệt viên đạt chứng nhất dưới dạng các mục `Ẩn danh #N` — danh tính tài khoản người tố cáo không bao giờ được hiển thị.
- Cọc khiến thông đồng đắt đỏ: phiếu sai mất INK thật, và một vi phạm đã chốt phân phối lại cọc của phía thua cho những người đứng đúng.
- Vai trò luôn theo tài khoản đang đăng nhập, không bao giờ theo một chế độ xem giả lập trong khung chat hay màn hình xem trước.

---

## 7. Stake INK, Boost Score và NFT

### 7.1 Mục đích

Stake là một tín hiệu khám phá. Độc giả tin một tác phẩm xứng đáng được chú ý có thể khóa INK phía sau nó trong một kỳ hạn chọn trước, và Boost Score của tác phẩm tăng. Stake không phải hợp đồng đầu tư: không lãi, không cổ tức, không chia doanh thu, và không bao giờ tạo INK.

### 7.2 Cơ chế

INK stake rời số dư khả dụng sang ô `stake_ink` kèm ngày đáo hạn. Kỳ hạn chạy từ 1 tới 180 ngày. Đến hạn, gốc về lại số dư khả dụng **100%**. Không có rút sớm; kỳ hạn chính là cam kết.

Điều kiện stake phụ thuộc tài khoản đang đăng nhập. Tác giả không stake được truyện của mình, và dịch giả đã ký hợp đồng không stake được tác phẩm họ dịch. Khi tác giả mở trang truyện của chính mình, thao tác stake bị vô hiệu kèm giải thích rằng tự stake bị loại để bảng xếp hạng Stake trung thực; dịch giả thấy thông báo tương đương.

### 7.3 Hệ số theo kỳ hạn

| Kỳ hạn | Hệ số |
|---|---|
| Dưới 60 ngày | 1.0× |
| 60 đến 89 ngày | 1.5× |
| 90 đến 179 ngày | 2.0× |
| Từ 180 ngày | 3.0× |

### 7.4 Boost Score

`Boost Score = INK stake × hệ số kỳ hạn`. Điểm này chỉ là đầu vào xếp hạng. Nó không phải số dư, không phải token, không chuyển nhượng, không đổi được gì. Khám phá hiển thị khối `Top Stake` và bảng xếp hạng stake đầy đủ, mỗi dòng gồm hạng, INK stake, hệ số, Boost Score và tín hiệu đọc, để một khoản stake lớn không thể lặng lẽ vượt một tác phẩm được đọc thật mà các con số không nằm phơi bày.

Ví dụ: 5.000 INK stake 120 ngày tạo 5.000 × 2.0 = 10.000 Boost Score và trả lại 5.000 INK khi đáo hạn.

### 7.5 Các quy tắc giữ stake trung thực

- Chỉ INK khả dụng mới stake được; doanh thu khóa, escrow và cọc thì không.
- Cùng một lượng INK không thể đỡ hai tác phẩm một lúc.
- Stake không cấp quyền đọc, quyền kiểm duyệt hay quyền dịch.
- Phán quyết vi phạm không tịch thu stake, vì stake không phải bảo chứng chất lượng; nó chỉ ngừng tính vào bảng xếp hạng nếu tác phẩm bị gỡ.
- Boost Score suy về không khi đáo hạn, tức khi gốc được trả.

### 7.6 Tình trạng NFT

NFT hiển thị trong sản phẩm như một thẻ trạng thái ghi **Đang phát triển**. Không có thao tác mint, không mua, không bán, và không kèm phát hành INK nào cho NFT ở thời điểm hiện tại.

Thiết kế dự kiến — chưa vận hành — là tiến trình Boost Score của một tác phẩm mở quyền mua NFT của tác phẩm đó. Giao dịch mua sẽ quyết toán bằng INK, không in INK, không hứa doanh thu, giá trị sang tay hay lợi nhuận, và hoàn toàn tùy chọn. Mọi triển khai tương lai sẽ được công bố như một phiên bản mới của tài liệu này trước khi bật, kèm phân tích hợp đồng, quyền nắm giữ và phạm vi tài phán.

---

## 8. Vai trò, huy hiệu và chứng chỉ

### 8.1 Độc giả

Độc giả không cần chứng chỉ. Huy hiệu độc giả ghi số chương đã đọc và chuỗi ngày đọc hiện hành, mở từ chính lịch sử đọc của tài khoản. Đọc miễn phí ở nơi tác giả đặt giá bằng không, và chương trả phí đòi một entitlement mua bằng INK khả dụng.

### 8.2 Tác giả

Huy hiệu tác giả ghi số tác phẩm đã xuất bản và tổng cọc đang giữ, mỗi tác phẩm 1.000 INK. Xuất bản đòi tài khoản đã liên kết Pi hợp lệ, hồ sơ tác phẩm hoàn chỉnh và cọc. Tác giả quản lý tác phẩm của mình và các bản dịch của tác phẩm mình, và được khiếu nại một lần mỗi vụ khi vi phạm bị xác nhận.

### 8.3 Dịch giả

Huy hiệu dịch giả ghi số cặp ngôn ngữ có chứng chỉ `ACTIVE`. Dịch giả chỉ ứng tuyển được cặp đã chứng chỉ, không ứng tuyển tác phẩm của chính mình, và không dịch một tác phẩm đã ký hợp đồng sang ngôn ngữ thứ hai nếu thiếu hợp đồng riêng.

### 8.4 Người đánh giá

Đánh giá ứng viên đòi đồng thời ba thứ: **chứng chỉ ngôn ngữ bản ngữ** active cho ngôn ngữ được chấm, **chứng chỉ người đánh giá** active cho ngôn ngữ đó, và tư cách người đánh giá (trust score ≥ 70; hệ số trả Tầng 2 cần ≥ 90). Người đánh giá không bao giờ thấy danh tính ứng viên, và tác giả không bao giờ thấy nhận xét của người đánh giá.

### 8.5 Kiểm duyệt viên

Kiểm duyệt viên giữ chứng chỉ ở **đúng một ngôn ngữ** và chỉ bao giờ thấy vụ bằng ngôn ngữ đó. Kiểm duyệt là việc theo ca: vụ đến qua hội đồng mù, mỗi ghế mang hạn 24 giờ, và **bậc kiểm duyệt** — Cấp 1 · Tập sự, Cấp 2 · Tin cậy, Cấp 3 · Tinh hoa — đạt được từ hồ sơ quyết định, không từ điểm bài thi.

| Quy tắc | Giá trị |
|---|---|
| Cửa sổ trượt | 15 vụ đã quyết gần nhất |
| Cấp 1 → Cấp 2 | ≥ 15 vụ, ≥ 80% khớp phán quyết chung cuộc, ≥ 80% chính xác trượt, ≥ 90% bỏ phiếu đúng hạn |
| Cấp 2 → Cấp 3 | ≥ 35 vụ tổng với ≥ 15 vụ quyết ở Cấp 2, ≥ 88% khớp, ≥ 86% chính xác trượt, ≥ 95% đúng hạn |
| Giáng từ Cấp 3 | chính xác trượt dưới 82% hoặc khớp tổng thể dưới 84% (tối thiểu 10 vụ ở bậc) |
| Giáng từ Cấp 2 | chính xác trượt dưới 75% hoặc khớp tổng thể dưới 76% (tối thiểu 10 vụ ở bậc) |
| Thi lại sau giáng bậc | 7 ngày |
| Thời gian lặng | 14 ngày sau vi phạm quy tắc, 30 ngày sau giáng bậc, trước khi thăng lại |
| Tự tạm dừng | 24 giờ khi liên tục trễ hạn ca |

Trọng số bậc (1.000 / 1.250 / 1.500‰) quyết định kích thước bảng chia thưởng ở mục 6.6 và cơ cấu ghế hội đồng ở mục 6.5. Xung đột lợi ích treo bậc tự động: mang huy hiệu Tác giả hoặc Dịch giả khóa nghĩa vụ kiểm duyệt cho tới khi vai trò được gỡ.

### 8.6 Thông số bài thi

| Tín chỉ | Cấu trúc | Đậu | Quy tắc riêng |
|---|---|---|---|
| Ngôn ngữ bản ngữ | 12 câu / 3 nhóm trọng số | 80 | tối thiểu 90 giây; nguội thi lại 72 giờ; mở khóa bài thi người đánh giá |
| Dịch giả (mỗi cặp có thứ tự) | 13 câu: NOVEL ×5, COMIC ×5, quy tắc ×3; trọng số 35/35/30; điểm 7/7/10 | 80 | nhóm chí mạng (hướng, danh tính, xung đột lợi ích, in tiền) khiến trượt bất kể tổng; trạng thái `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Người đánh giá | 12 câu: 3/5/4; trọng số 30/40/30 | 80 | đòi chứng chỉ bản ngữ cùng ngôn ngữ; tối thiểu 90 giây; nguội 72 giờ |
| Kiểm duyệt | 12 câu: quy tắc ×5, kinh tế ×5, rubric ×2; trọng số 35/35/30; điểm 7/7/15; giới hạn 45 phút | 80 | tôn trọng câu chí mạng; tối thiểu 90 giây; nguội 72 giờ; **một ngôn ngữ mỗi chứng chỉ**; là nhân sự của cổng mở trung tâm |

Mọi bài thi đều miễn phí. Không bài thi nào trả INK, và không bài thi nào mua được. Một lượt trượt chờ khoảng nguội chứ không chờ một khoản thanh toán.

### 8.7 Tách biệt huy hiệu, chứng chỉ và bậc

Huy hiệu mô tả hoạt động; chứng chỉ mô tả năng lực đã xác minh; bậc mô tả độ tin cậy rà soát. Đó là ba hệ thống khác nhau và không hệ thống nào mua được. Giữ huy hiệu Tác giả không biến tài khoản thành kiểm duyệt viên, giữ bậc kiểm duyệt Cấp 3 không biến nó thành người đánh giá, và giữ chứng chỉ dịch giả không cấp quyền đánh giá.

---

## 9. Lộ trình

Lộ trình viết theo các giai đoạn kiểm chứng được thay vì danh sách tính năng. Mỗi giai đoạn nêu rõ điều gì phải đúng trước khi giai đoạn sau bắt đầu.

### Giai đoạn 0 — Nền tảng (hoàn tất trong client demo)

Mô hình nội dung cho `NOVEL` và `COMIC`; giá chương; ví với vùng khả dụng và vùng khóa; sổ cái ghi kép kèm khóa chống trùng; quy đổi 100 INK = 1 Pi cố định; giao diện mười hai ngôn ngữ; hồ sơ, cài đặt và chính sách trắng này.

**Xong khi:** mọi thay đổi số dư là một giao dịch sổ cái cân bằng, thử lại không bao giờ nhân đôi giao dịch, và không màn hình nào bị làm cho hiển thị một số dư mà sổ cái không chứa.

### Giai đoạn 1 — Đọc (hoàn tất trong client demo)

Khám phá, tìm kiếm, bộ lọc, trang truyện, trình đọc chương, tủ sách, tiến độ đọc, cài đặt chữ và bố cục, watermark và chống sao chép, các ấn bản dịch với entitlement riêng.

**Xong khi:** một độc giả đi từ Khám phá tới một chương trả phí, mở khóa, đọc offline sau khi mở, và thấy cùng tiến độ trên thiết bị thứ hai.

### Giai đoạn 2 — Kinh tế (hoàn tất trong client demo, chờ thanh toán hosted)

Cọc truyện, cọc ứng tuyển dịch, khóa doanh thu 90 ngày, phân bổ 90 / 1 / 9, tỷ lệ chia bản dịch, tip, hoa hồng mời, cọc khiếu nại, quỹ đánh giá và bảng chia vi phạm.

**Xong khi:** một năm mô phỏng gồm mở khóa, hoàn tiền, thu hồi, chia quỹ và làm tròn produce một sổ cái cân tới từng cent với một tệp đối soát độc lập.

### Giai đoạn 3 — Rà soát và Niềm tin (phần lớn hoàn tất trong client demo)

Trung tâm tố cáo với cổng nhân sự 20 kiểm duyệt viên, hàng đợi treo, hội đồng mù với ca 24 giờ và phễu bỏ phiếu 48 giờ, quyết toán theo trọng số bậc, khiếu nại, luồng tố cáo bản dịch với bước phản hồi 72 giờ của dịch giả, Trung tâm đánh giá với phiên ẩn 10 ngày, thang bậc kiểm duyệt, nhắc nhở và chấm dứt hợp đồng của tác giả, và nhật ký kiểm toán cho mọi hành động đặc quyền.

**Xong khi:** một vụ vi phạm trọn vẹn — tố cáo, kích hoạt nhân sự, đủ số, phiếu, phán quyết, khiếu nại, hoàn tiền, chia quỹ và đối soát — chạy được end-to-end trong giao diện và dựng lại được chỉ từ nhật ký kiểm toán.

### Giai đoạn 4 — V1 công khai (hosted)

Thanh toán Pi thật với khoản nạp đã xác minh và hàng đợi rút đã ký, KYC cho rút tiền, API và storage hosted, phân phối qua CDN với liên ký, push notification, dashboard vận hành, backup và khôi phục point-in-time, điều khoản và chính sách quyền riêng tư công khai, rà soát pháp lý của mô hình INK theo từng tài phán.

**Xong khi:** một độc giả nạp Pi, mở khóa một chương, đọc nó, và một tác giả rút doanh thu đã giải phóng, với mọi bước đối soát khớp kho Pi và sao kê ngân hàng hoặc sàn.

### Giai đoạn 5 — Scale

Tách dịch vụ tìm kiếm, read replica, cache edge cho chương phổ biến, phân vùng nhật ký truy cập, trả thưởng theo lô, QA ngôn ngữ mở rộng, nhân sự kiểm duyệt theo ngôn ngữ (cổng nhân sự khiến các ngôn ngữ thiếu người lộ ra theo thiết kế), và chương trình NFT chỉ khi rà soát pháp lý và sản phẩm ở mục 7.6 hoàn tất.

**Xong khi:** nền tảng giữ các mục tiêu độ trễ và đối soát dưới tải liên tục, ở mọi ngôn ngữ được ghim, mà không thêm một đường phát hành INK nào.

---

## 10. Bảo mật, tuân thủ và rủi ro

### 10.1 Toàn vẹn sổ cái

Số dư suy ra từ một sổ cái chỉ-thêm, không bao giờ lưu như một con số sửa trực tiếp. Mọi thao tác mang khóa chống trùng, và cơ sở dữ liệu từ chối mọi giao dịch có bút không tổng bằng không. Lệnh rút xếp hàng, ký số và đối soát với kho Pi. Việc đối soát hằng ngày so tổng sổ cái, tổng kho và sao kê cổng; một lệch đối soát sẽ báo động cho operator và đóng băng rút tiền tới khi xử lý xong.

### 10.2 Nắm giữ Pi và thanh toán

Khoản nạp đòi một giao dịch on-chain đã xác nhận khớp mã tham chiếu tài khoản. Lệnh rút đòi đích đã xác minh, một yêu cầu đã ký và, trên một ngưỡng, phê duyệt lần hai. Phí 0.01 Pi bù chi phí mạng và ghi bằng Pi. INKBAY không cho vay, không cầm cố lại và không đầu tư Pi của khách; kho giữ Pi để bảo chứng lượng INK lưu hành một-một theo tỷ giá cố định.

### 10.3 Bảo vệ nội dung

Chương phân phối từng trang qua liên ký có hạn ngắn ràng buộc tài khoản và phiên đọc. Chống sao chép, watermark theo phiên và nhật ký truy cập hỗ trợ lần theo bản rò rỉ. Entitlement kiểm tra phía server cho từng trang, nên việc giấu một control phía client không bao giờ mở được quyền truy cập.

### 10.4 Toàn vẹn kiểm duyệt

Danh tính kiểm duyệt viên và người đánh giá được che; ngay cả roster đơn tố cáo dành cho kiểm duyệt viên cũng chỉ lộ nhãn `Ẩn danh #N`. Hội đồng là mù: thành phần ẩn trong lúc phiếu còn mở, và ghế tự động chuyển khi ca bị lỡ. Cọc khiến việc bỏ phiếu gian đắt đỏ. Tác giả, dịch giả và người tố cáo bị loại khỏi mọi vụ họ có lợi ích. Mọi phán quyết, phiếu, gia hạn, xét lại, gỡ vụ và khiếu nại đều ghi vào nhật ký kiểm toán mà những người bị mô tả trong đó không thể sửa.

### 10.5 Rủi ro kinh tế

- **Rủi ro tỷ giá.** Mức neo 100 INK = 1 Pi là quy tắc sản phẩm, không phải giá thị trường. Nếu bản thân Pi mất giá, INK mất giá y như vậy.
- **Rủi ro thanh khoản.** Rút tiền phụ thuộc kho và điều kiện mạng Pi. Hàng đợi có thể dài ra khi mạng tắc nghẽn.
- **Thiếu hụt hoàn trả.** Một vi phạm phát hiện muộn có thể vượt số tiền còn thu hồi được. Phần thiếu thành nợ có theo dõi, không phải tiền tức thì.
- **Tập trung.** Vài người stake lớn có thể thống trị bảng Boost; vì vậy bảng xếp hạng công bố stake thô và tín hiệu đọc ngay cạnh điểm.
- **Rủi ro nhu cầu.** Nếu độc giả không mở khóa chương, nhà sáng tạo không kiếm được gì. Không có trợ cấp nào che điều đó.
- **Rủi ro nhân sự.** Một ngôn ngữ có dưới 20 kiểm duyệt viên đạt chứng chỉ sẽ chất đống vụ treo thay vì xét xử. Tồn đọng hiện hình theo thiết kế; tuyển người là đòn bẩy duy nhất.

### 10.6 Rủi ro ngôn ngữ và AI

Dịch AI cho giao diện có thể dịch sai thuật ngữ, nên mười hai ngôn ngữ ghim được dịch đầy đủ, ngôn ngữ AI mang cảnh báo, khóa thiếu fallback sang tiếng Anh, và sách trắng này nêu rõ bản tiếng Anh là bản gốc. Dịch máy nội dung bị trừ điểm tường minh trong chấm điểm dịch giả và người đánh giá; nó không thay thế dịch giả đạt chứng chỉ.

### 10.7 Rủi ro pháp lý và nền tảng phân phối

Mô hình INK có thể bị đối xử khác nhau giữa các tài phán, và bản thân Pi chịu vị thế pháp lý riêng. Vì vậy INKBAY: giữ INK không chuyển nhượng ngoài các luồng có tài liệu, không trả lợi suất, không bán token, không công bố kỳ vọng lợi nhuận, đòi KYC cho rút tiền, lưu hồ sơ phục vụ kiểm toán, và rà soát từng thị trường trước khi mở. Phân phối mobile có thể đòi quy tắc in-app purchase khác với thanh toán Pi trực tiếp; giá theo kênh sẽ công bố riêng khi cần.

### 10.8 Rủi ro vận hành

Phân phối nội dung, webhook thanh toán và tiến trình định kỳ là các điểm chết đơn lẻ nếu không giám sát. INKBAY theo dõi p95 latency, tỷ lệ webhook lỗi, độ trễ job và mismatch đối soát; chạy backup kèm khôi phục point-in-time; và diễn tập khôi phục dịch vụ từ backup. Một job giải phóng trễ không bao giờ đổi một số tiền, chỉ đổi thời điểm của nó.

### 10.9 Điều INKBAY không hứa

INKBAY không hứa INK sẽ tăng giá, Pi sẽ giữ giá, một tác phẩm sẽ kiếm được tiền, một bản dịch sẽ được chọn, một khiếu nại sẽ thắng, hay một NFT sẽ có giá trị sang tay. Nó chỉ hứa các quy tắc đã công bố: một tỷ giá cố định, một sổ cái cân bằng, cọc hoàn được nơi đã ghi, cọc mất được nơi đã ghi, và các thời hạn được thực thi.

---

## 11. Phụ lục tham số

| Tham số | Giá trị |
|---|---|
| Tỷ giá | 100 INK = 1 Pi |
| Phí rút | 0.01 Pi |
| Làm tròn | Floor tới 0.01 INK; phần dư về Quỹ dư đối soát (`RCN-*`) |
| Phần sáng tạo của mở khóa | 90% |
| Hoa hồng mời | 1% giá mở khóa, trích từ phí nền tảng, xem xét 90 ngày |
| Phần nền tảng | 9% ròng, 10% gộp |
| Khoảng chia dịch giả | 10%–80% bước 1 điểm, khóa sau khi chọn dịch giả |
| Tip | 100% cho người nhận, khả dụng ngay |
| Khóa doanh thu | 90 ngày |
| Cọc truyện | 1.000 INK mỗi tác phẩm, 90 ngày, mất khi vi phạm dù kỳ chưa hết |
| Cọc ứng tuyển dịch | 200 INK, hàng đợi 30 ngày, hoàn được tới khi phiên mở |
| Cọc mỗi lượt đánh giá | 2 INK cho mỗi ghế đã ngồi |
| Quỹ đánh giá | 200 + 2N INK cho N ghế đã ngồi |
| Phiên đánh giá | 10 ngày, ẩn danh, tối đa 12 người đánh giá |
| Tiêu chí đánh giá | Độ sát nghĩa, Sự tự nhiên, Xưng hô & sắc thái, Không dịch máy (mỗi tiêu chí 1–5, trọng số bằng nhau) |
| Nhận xét đánh giá | Tối thiểu 20 ký tự |
| Lệch đồng thuận | 1.25 điểm so với trung vị khiến bài mất hiệu lực |
| Sàn trust của người đánh giá | 70 để được chấm; 90 cho trọng số Tầng 2 |
| Trọng số bậc đánh giá | 1.000‰ / 1.500‰ |
| Nhân sự mở trung tâm | ≥ 20 chứng chỉ kiểm duyệt đơn ngữ ACTIVE mỗi ngôn ngữ |
| Hàng đợi treo | không giữ cọc, không hết hạn, ân hạn nạp 14 ngày khi kích hoạt |
| Cọc tố cáo của độc giả | 20 INK |
| Lý do tố cáo | Quy chuẩn nội dung; bản quyền (tác phẩm gốc); nguồn giả (tác phẩm khai nguồn web2); Lý do khác với ≥ 8 ký tự tự nhập |
| Số đơn mở vụ | 5 độc giả phân biệt trong 30 ngày (sau kích hoạt) |
| Cọc phiếu kiểm duyệt | 5 INK |
| Ghế hội đồng | floor(40% / 30% / 10% theo bậc); dự phòng floor(60% Cấp 1) |
| Ca hội đồng | 24 giờ mỗi ghế, tối đa 3 lần chuyển, treo 7 ngày mỗi lần vắng (trần 30 ngày) |
| Kết luận sớm | 100% ghế đã ngồi đã phiếu; dự phòng ≥ 2/3 ghế và ≥ 60% phiếu hợp lệ |
| Phễu bỏ phiếu | ≥ 10 phiếu hợp lệ trong 48 giờ, một gia hạn 48 giờ, dưới ngưỡng thì gỡ vụ và hoàn đủ |
| Hội đồng tắc | treo vụ, hoàn cọc, tố cáo lại sau 30 ngày |
| Hòa phiếu | chốt thành `NO_VIOLATION` |
| Trọng số bậc kiểm duyệt | 1.000 / 1.250 / 1.500‰ (theo bậc, không theo điểm thi) |
| Chia quỹ vi phạm | 20% người tố cáo đúng, 80% kiểm duyệt viên đúng, từ cọc truyện + cọc khiếu nại + cọc sai phía |
| Khiếu nại thắng | 100% cọc người tố cáo và cọc phiếu sai chảy về phiếu đúng |
| Cọc và cửa sổ khiếu nại | 100 INK, 72 giờ |
| Tố cáo bản dịch | độc giả không cọc; dịch giả phản hồi trong 72 giờ; tác giả: nhắc nhở hoặc chấm dứt hợp đồng |
| Hệ số stake | 1.0× / 1.5× / 2.0× / 3.0× tại 60 / 90 / 180 ngày; kỳ hạn 1–180 ngày |
| Boost Score | INK stake × hệ số kỳ hạn |
| Chứng chỉ kiểm duyệt | một ngôn ngữ mỗi chứng chỉ; 12 câu; nguội 72 giờ |
| Ngôn ngữ giao diện | 12 ngôn ngữ ghim, còn lại dịch AI với fallback tiếng Anh |
| Định dạng nội dung | `NOVEL`, `COMIC`; không âm thanh |

---

## 12. Bảng thuật ngữ

**INK** — đơn vị hạch toán bên trong INKBAY, cố định 100 INK mỗi Pi, chỉ sinh bởi nạp và chỉ hủy bởi rút.

**Pi** — đồng tiền bên ngoài dùng để nạp vào INK và nhận khi rút ra.

**Novel** — tác phẩm định dạng chữ gồm các khối văn bản có thứ tự.

**Comic** — tác phẩm minh họa gồm các trang hình ảnh có thứ tự kèm chữ phủ tùy chọn.

**Ấn bản** — một phiên bản ngôn ngữ của tác phẩm. Ấn bản gốc và mỗi ấn bản dịch có chương, giá và entitlement riêng.

**Entitlement** — quyền đã ghi nhận của một tài khoản được đọc một chương cụ thể của một ấn bản cụ thể.

**Cọc (escrow)** — INK hệ thống giữ hộ một người tham gia theo kỳ hạn và điều kiện xác định, như cọc truyện 1.000 INK hay cọc ứng tuyển dịch 200 INK.

**Ô (bucket)** — một vùng có tên của số dư khóa, như `translation_90d`, `story_deposit_90d`, `review_stake` hay `stake_ink`.

**Nhân sự (census)** — số chứng chỉ kiểm duyệt đơn ngữ ACTIVE của một ngôn ngữ; ngưỡng 20 là cổng mở Trung tâm tố cáo của ngôn ngữ đó.

**Hàng đợi treo** — giai đoạn giữ các đơn tố cáo hợp lệ ở ngôn ngữ chưa đủ nhân sự: không thu cọc, không hết hạn, kích hoạt bởi sự kiện hợp lệ kế tiếp.

**Hội đồng mù** — dàn kiểm duyệt viên xét một vụ, lắp ghế theo bậc mà ẩn thành phần, mỗi ghế bị ràng bởi ca 24 giờ.

**Ca ("Ca của tôi")** — cửa sổ bỏ phiếu 24 giờ của một ghế hội đồng; lỡ ca khiến ghế bị chuyển và bị treo khi xếp lịch lại.

**Tỷ lệ chia (split)** — phần chia đã công bố của 90% sáng tạo giữa tác giả và dịch giả cho một ấn bản dịch.

**`split_unset`** — trạng thái chặn mở khóa khi ấn bản dịch chưa có hợp đồng kèm tỷ lệ chia công bố.

**Thu hồi (clawback)** — đảo ngược một khoản đã giải phóng hoặc đang khóa sau vi phạm được xác nhận, gồm hoàn theo tỷ lệ khi kỳ khóa đã qua.

**Quỹ dư đối soát** — tài khoản nhận các phần dư làm tròn, gắn mã vụ `RCN-` (`RCN-RV-` cho phiên đánh giá).

**Bậc kiểm duyệt** — mức độ tin cậy của một kiểm duyệt viên (Tập sự, Tin cậy, Tinh hoa) đạt được từ độ chính xác và đúng hạn của các ca; nó quyết số ghế hội đồng và trọng số thưởng.

**Bậc người đánh giá** — mức tương đương trong phiên đánh giá tuyển dịch, suy từ trust score; nó gia quyền quỹ chi (200 + 2N).

**Boost Score** — INK stake nhân hệ số kỳ hạn; một tín hiệu xếp hạng đơn thuần.

**Người đánh giá bản ngữ** — tài khoản giữ chứng chỉ bản ngữ cộng chứng chỉ người đánh giá cho cùng một ngôn ngữ.

**Ngôn ngữ ghim** — một trong mười hai ngôn ngữ giao diện được dịch đầy đủ: `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*Tài liệu này là phiên bản 2.0. Mọi thay đổi về tỷ giá, mức cọc, thời hạn, ngưỡng hoặc phân bổ đều được công bố thành một phiên bản mới, kèm ngày hiệu lực và các loại giao dịch sổ cái mà nó tác động.*
