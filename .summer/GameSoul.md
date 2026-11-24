# InkBay - linh hồn sản phẩm

Nền tảng đọc truyện chữ của tác giả Việt, nơi tác giả giữ 88% doanh thu và mọi đồng tiền đều nhìn thấy được.

Đơn vị tiền tệ trong ứng dụng là **INK** (tỷ giá chuẩn 100 INK = 1 Pi).

## Giọng điệu

Điềm tĩnh, văn chương, không hô hào. Câu ngắn, giàu hình ảnh, tiếng Việt tự nhiên. Tránh từ ngữ quảng cáo kiểu "siêu phẩm", "đỉnh cao".

## Nhận diện

- Giấy ấm `#f4eee3`, mực `#1a1613`, điểm nhấn đỏ son `#a6382a`.
- Chữ đọc và tiêu đề: Literata (serif, đủ dấu tiếng Việt). Giao diện: Segoe UI.
- Bìa truyện là gradient tối + glyph lớn, không dùng ảnh minh hoạ.
- Bốn nền đọc: giấy sáng, vàng sepia, tối, đêm.

## Dữ liệu mẫu

8 truyện, 4 tác giả hư cấu (Hạ Vũ, Trần Mộc, Linh San, Đỗ Nam), nội dung do trợ lý viết, không lấy từ nguồn khác.

## Chương trình tác giả

- Mỗi tác phẩm đăng mới khóa ký quỹ 1.000 INK (= 10 Pi) trong 90 ngày; không có vi phạm đúng thì hoàn đủ 1.000 INK khi hết chu kỳ.
- Đăng tác phẩm lần đầu kích hoạt Huy hiệu Tác giả và đóng ngay quyền nhận ca kiểm duyệt mới (LOCKED_CONFLICT_OF_INTEREST); ca đang mở được hoàn tất. Tác giả không tự stake vào truyện của mình.
- Nguồn gốc tác phẩm: viết lần đầu, hoặc đã đăng song song Web2 & Web3 kèm mã xác minh chính chủ đặt trong mô tả tài khoản Web2 để nhận nhãn "Đã xác thực tác giả gốc".
- Bị tố cáo: đủ 5 độc giả khác nhau trong 30 ngày mở phễu 48h (gia hạn tối đa một lần); >= 90% đồng thuận thì nhận hồ sơ chi tiết và có quyền khiếu nại bằng cọc 100 INK.
- Khiếu nại được xét lại ở Cấp 2 & Cấp 3 (hoặc 50% Cấp 1 nếu chưa có Cấp 2). Thắng: giữ chu kỳ 90 ngày và hoàn 100 INK. Thua hoặc không khiếu nại: tịch thu 1.100 INK (có khiếu nại) hoặc 1.000 INK, chia 20% / 80% theo Trung tâm tố cáo.
- Tác giả vẫn nhận 88% doanh thu và Tip trong thời gian ký quỹ.

## Chương trình dịch giả

- Ba cấp: Cộng tác viên (hồ sơ + bản dịch thử), Dịch giả Chính thức (1 truyện được duyệt, 10 chương tốt, huy hiệu + chia doanh thu), Trưởng nhóm/Hiệu đính (3 truyện chất lượng cao, uy tín top ngôn ngữ, được hiệu đính và lập nhóm).
- Hai kênh vào: tác giả đăng tin tuyển theo ngôn ngữ (tỷ lệ chia, nhịp chương, ghi chú văn phong) và độc giả tự ứng tuyển trên trang truyện đang cho phép dịch.
- Phễu 3 lớp: hồ sơ + bản dịch thử 500–800 từ (kèm Story Glossary, cảnh báo dán nhanh) → hội đồng bản ngữ chấm ẩn danh 3 tiêu chí 1–5 sao, nhận xét ≥ 20 ký tự → tác giả duyệt trên Thẻ báo cáo thẩm định.
- Chống đánh giá ẩu: lượt chấm chỉ hợp lệ khi lệch tối đa ±1,5 so với mặt bằng, tối đa 5 lượt/ngày, hợp lệ +2 điểm đóng góp. Phiên tự chốt ở 10 lượt hợp lệ hoặc 48 giờ với tối thiểu 3 lượt.
- Thẻ thẩm định gồm cấp dịch giả, số truyện, tỷ lệ bỏ dở, điểm cộng đồng, thuật ngữ, cảnh báo dịch máy và nhận xét tiêu biểu đã dịch sang tiếng Việt. Duyệt = cấp quyền dịch + hợp nhất bản thử vào Chương 1; từ chối = mở lại cho ứng viên khác.
- Không gian dịch: trình song song bản gốc khóa và bản dịch, gợi ý thuật ngữ, đếm từ, chế độ bong bóng thoại webtoon. Khóa độc quyền 14 ngày; bỏ dở 21 ngày thì mở tiếp nhận từ chương chưa dịch, doanh thu chương cũ vẫn thuộc dịch giả cũ.
- Chia 70% tác giả · 20% dịch giả · 10% nền tảng trên mỗi giao dịch của phiên bản ngôn ngữ. Bảng điều khiển có tiến độ chương, độc giả, doanh thu tích lũy, lịch sử đối soát và rút về ví.
- Độc giả bôi đen câu sai trong bản dịch để báo lỗi; khi dịch giả xác nhận, bản dịch cập nhật và người báo đúng nhận +1 điểm đóng góp.
- Dữ liệu demo: bộ truyện Kẻ Săn Ký Ức, 3 dự án dịch và 4 hồ sơ ứng viên. Gọi translator_demo_reset() để đặt lại toàn bộ.

## Trung tâm Dịch giả (cọc 200 INK & hàng chờ 30 ngày)

- Bộ lọc khóa cứng theo Chứng chỉ Dịch giả ACTIVE: chỉ hiện đơn đúng cặp ngôn ngữ; đơn sai cặp bị gom vào thẻ khóa kèm lý do.
- Tác giả có chứng chỉ vẫn được ứng tuyển dịch truyện của tác giả khác. Đơn thuộc chính tác phẩm của mình bị đánh dấu "Tác phẩm của bạn" và khóa nút; engine kiểm tra `job.author_id === currentUser.id` trước mọi bước nên không gửi bài và không khóa 200 INK.
- Nộp bài: trừ đúng 200 INK từ số dư khả dụng sang ESCROW, mở phiên đánh giá mù. Chỉ ứng viên được tác giả chấp nhận mất 200 INK (chi trả hội đồng bản ngữ); tài khoản được nhận bật `hasTranslatorBadge`.
- Mỗi tác phẩm + cặp ngôn ngữ nhận duy nhất 1 dịch giả. Ứng viên còn lại chuyển `WAITLISTED_30D`; hết 30 ngày tự rời danh sách (`EXPIRED_REMOVED`) và hoàn đủ 200 INK về số dư khả dụng, ghi rõ trên Ví Pi & INK.
- Huy hiệu Tác giả hoặc Dịch giả khóa kiểm duyệt/thẩm định chéo: `role_allows("moderate")` chỉ true khi vai Độc giả và `reviewer_conflict_reason()` rỗng. Tác giả đã có chứng chỉ vào thẳng Trung tâm Dịch giả, giữ nguyên huy hiệu.
- Hợp đồng dịch khóa doanh thu mở khóa 90 ngày (Tip dùng ngay), cấm tự stake vào bản dịch của mình; vi phạm chất lượng không hoàn tiền mở chương và gửi hồ sơ cho tác giả quyết định.
- Kiểm thử: `tests/translator_marketplace_smoke.gd` cho hàm thuần và `debug_recruitment_smoke()` cho toàn bộ luồng cọc/duyệt/hàng chờ trên ví tạm.

## Trung tâm Dịch giả — góc nhìn Độc giả & Dịch giả

- Màn hình `TranslatorPortalScreen` (tab Dịch thuật) chỉ phục vụ Độc giả và Dịch giả; luồng quản lý của Tác giả nằm ở tab Sáng tác › Dịch thuật. Bốn tab: Tuyển dụng, Đang ứng tuyển, Không gian, Thu nhập.
- Header hiện Chứng chỉ Dịch giả (`ACTIVE` kèm cặp ngôn ngữ) hoặc "Chưa có chứng chỉ dịch giả", tách bạch INK khả dụng và INK đang bị khóa theo 100 INK = 1 Pi; ô tìm kiếm + bộ lọc ngôn ngữ bản dịch và định dạng (NOVEL/COMIC) chạy chung trên một danh sách tin tuyển.
- Ứng tuyển: chặn ngay khi tin thuộc chính mình (`job.authorId == currentUser.id`, cấm tự dịch truyện của mình). Thiếu chứng chỉ ACTIVE khớp ngôn ngữ đích thì mở thông báo kèm nút "Thi Chứng chỉ Dịch giả" điều hướng sang màn thi với ngôn ngữ đích chọn sẵn. Cặp đang mở đề: EN–VI, ZH–VI, JA–VI; KO–VI và FR–VI hiện nút giải thích bị khóa (bản mô phỏng chưa mở đề).
- Đặt cọc đúng 200 INK từ INK khả dụng để vào Hàng chờ 30 ngày; kết quả đánh giá đã lưu giữ nguyên, hết 30 ngày tự hoàn đủ 200 INK về số dư khả dụng.
- Bản dịch của tôi: tiến độ chương, doanh thu mở khóa khóa 90 ngày, cảnh báo chất lượng (dịch máy / sơ sài / lệch nghĩa, không hoàn tiền mở chương) kèm nút "Khiếu nại ngay (Cọc 100 INK)": hội đồng gồm tài khoản `!hasAuthorBadge && !hasTranslatorBadge` khớp ngôn ngữ bản địa, thời hạn 72 giờ; thắng thì hoàn 100 INK và gỡ cảnh báo, thua thì giữ nguyên cảnh báo và cho phép chấm dứt hợp đồng.
- Mọi thao tác chỉ chuyển INK giữa số dư khả dụng, ESCROW và hoàn cọc; không in INK ảo ở bất kỳ bước nào.
- Mã: `scripts/translator_portal_engine.gd` (hàm thuần), `scripts/recruitment_flow_state.gd`, giao diện `scripts/mobile/m_translator.gd` cùng `m_translator_cert.gd`; kiểm thử `tests/translator_portal_smoke.gd` (92 check) chạy trong `tests/run_comic_smoke.gd`.

## Sáng tác mở cho mọi vai & chọn dịch giả từ hàng chờ

- Giao diện Sáng tác không bị khóa theo vai: độc giả luôn vào được. Ai đăng một tác phẩm và ký quỹ đúng 1.000 INK trong 90 ngày cũng trở thành tác giả; huy hiệu Tác giả tự bật khi tài khoản có tác phẩm đã đăng, không cần thao tác riêng.
- Tổng quan, Tác phẩm, Dịch thuật và Cộng đồng đọc đúng dữ liệu của tài khoản đang đăng nhập: doanh thu, tác phẩm sở hữu, job dịch, hàng chờ và feed cộng đồng đều tách theo tài khoản, không lẫn dữ liệu mẫu của tác giả khác.
- Hàng chờ giữ nguyên kết quả đánh giá đã lưu của từng ứng viên (điểm, nhận xét sát nghĩa/xưng hô/sắc thái, bài test chữ hoặc 10 ảnh truyện tranh) khi xem lại và khi được chọn; không ghi đè, không xóa.
- Tác giả chọn tối đa 1 dịch giả cho mỗi ngôn ngữ của bộ truyện. Cấm tự chọn chính mình làm dịch giả cho truyện của mình. Khi chọn, cọc 200 INK của ứng viên được chốt một lần (phân bổ công đánh giá theo tỷ lệ), không trừ thêm ví tác giả và không in INK mới.
- Hết 30 ngày mà chưa được nhận: ứng viên tự rời hàng chờ và được hoàn đủ 200 INK về số dư khả dụng, ghi rõ trên Ví Pi & INK.
- Hết hàng chờ: khóa nút chọn, hiện thông báo "Hàng chờ đã hết — Vui lòng đăng tin tuyển dịch giả mới." và bắt buộc mở form đăng tin mới (truyện chữ: đoạn test 200–500 từ; truyện tranh: đúng 10 ảnh đúng chuẩn kích thước).
- Kiểm thử: `tests/waitlist_hiring_smoke.gd` phủ giữ điểm đánh giá, chọn từ hàng chờ, chặn trùng ngôn ngữ, chặn tự dịch, hoàn cọc 30 ngày, khóa khi hết hàng chờ và form tuyển mới.

## Tổng quan Sáng tác

- Bốn tab Sáng tác luôn mở cho mọi tài khoản. Header hiện huy hiệu (Tác giả / Dịch giả / Độc giả), tách bạch INK khả dụng và INK đang bị khóa kèm quy đổi 100 INK = 1 Pi, cùng hai nút nhanh Đăng truyện chữ (NOVEL) và Đăng truyện tranh (COMIC: ảnh chuẩn 1080 px, bài test đúng 10 ảnh).
- Ba thẻ chỉ số cốt lõi: tổng INK Stake nhận được, tổng lượt đọc hợp lệ (đã chống đếm trùng) và INK khóa 90 ngày (ký quỹ 1.000 INK + doanh thu bản dịch đang khóa). Không đặt khu Bản dịch hay Hàng chờ dịch giả ở đây; hai phần đó thuộc tab Dịch thuật.
- "Tác phẩm đang vận hành" liệt kê truyện của chính tài khoản: NOVEL/COMIC, Tự sáng tác/Nguồn Web2, ngôn ngữ gốc, tên, thể loại chuẩn, INK Stake, lượt đọc, số bản dịch, trạng thái ký quỹ 90 ngày và nút mở ngay phòng chat Cộng đồng của bộ truyện.
- "Việc cần xử lý ngay" có hai nhóm: A — tác phẩm của chính tác giả đang bị tố cáo, mở luồng Khiếu nại ngay (cọc đúng 100 INK từ số dư khả dụng, tuyến Cấp 2 & 3 hoặc 50% Cấp 1, cảnh báo tịch thu 1.100 INK chia 20/80, hoàn INK mở khóa theo Phương án A, thắng thì hoàn 100 INK); B — bản dịch thuộc truyện của tác giả bị tố cáo dịch máy/sơ sài/lệch nghĩa, mở luồng xem xét chấm dứt hợp đồng (không hoàn tiền mở chương, không phát sinh INK).
- Huy hiệu trên tab chỉ đếm việc còn làm được: vụ còn mở khiếu nại + báo cáo chất lượng chờ quyết định; vụ đang xét lại chỉ hiện dòng thông tin.
- Chỉ đọc và tổng hợp số liệu: không cộng, in hay hoàn INK ở bất kỳ thẻ thống kê, khiếu nại hay cập nhật hợp đồng nào.
- Mã: `scripts/creator_overview_engine.gd` (hàm thuần), `scripts/creator_overview_state.gd` (báo cáo chất lượng mẫu của Hạ Vũ), giao diện trong `scripts/mobile/m_studio.gd`, lối tắt chat `MStoryDetailView.open_community_only`; kiểm thử `tests/creator_overview_smoke.gd` (92 check) trong `tests/run_comic_smoke.gd`.

## Trình đọc chương

- Giữ nguyên tỷ giá 100 INK = 1 Pi ở mọi giá mở khóa, tip và cọc; không phát sinh INK thưởng.
- Chuyển bản gốc/bản dịch ngay trong trình đọc; bản dịch ghi rõ dịch giả phụ trách.
- Pager chương nằm ngay sau nội dung; khối Ủng hộ & minh bạch đặt dưới pager để đọc liền mạch.
- Tip chuyển thẳng INK cho Tác giả hoặc Dịch giả đang phụ trách phiên bản đang đọc, lưu lịch sử theo người nhận.
- Chỉ người đọc được stake 1–90 ngày; tác giả và dịch giả phụ trách bị khóa. Hết hạn hoàn đúng 100% gốc, điểm stake chỉ mở quyền mua NFT.
- Tố cáo cọc 20 INK, chọn cả bộ truyện hoặc một chương; tố cáo đúng hoàn cọc và nhận 20% từ cọc 1.000 INK của tác phẩm vi phạm, sai thì mất cọc. Vụ việc vào cửa sổ gom 30 ngày; đủ 5 độc giả khác nhau thì mở phễu Cấp 1 48 giờ ở Trung tâm tố cáo.
- Bôi đen & báo lỗi câu dịch chỉ xuất hiện khi đang đọc bản dịch; bản gốc không có khối Bản dịch cộng đồng. Form báo lỗi luôn hiển thị đúng nội dung chương đang đọc.

## Tác phẩm trong Sáng tác

- Tab Tác phẩm liệt kê đúng truyện của tài khoản đang xem: NOVEL/COMIC (khóa sau xuất bản), Tự sáng tác/Nguồn Web2, ngôn ngữ gốc, thể loại chuẩn, INK Stake, lượt đọc, số bản dịch, chương và trạng thái ký quỹ 1.000 INK / 90 ngày; lọc theo định dạng, 8 thể loại, nguồn và tìm theo tên/tác giả, cập nhật tại chỗ khi đổi chip lọc.
- Xóa tác phẩm: hộp xác nhận nêu rõ hoàn 100% cọc tố cáo (và cọc khiếu nại còn giữ) cho từng người, ký quỹ 1.000 INK vẫn khóa đủ 90 ngày rồi mới hoàn; xóa đóng job/hợp đồng dịch và gỡ dữ liệu đọc của truyện, không in INK ảo.
- Mã: `scripts/creator_works_engine.gd` (hàm thuần), `scripts/creator_works_state.gd` (xóa + dòng tiền), `ReportCenterState.refund_reporters_for_deleted_story`, `NetStore.delete_author_story`, giao diện trong `scripts/mobile/m_studio.gd`; kiểm thử `tests/creator_works_smoke.gd` (94 check).

## Dịch thuật trong Sáng tác

- Tab Dịch thuật chỉ dành cho góc nhìn tác giả: header hiện huy hiệu tác giả, INK khả dụng và INK đang bị khóa kèm tỷ giá 100 INK = 1 Pi, bộ chọn bộ truyện của chính tài khoản (định dạng đã khóa NOVEL/COMIC, Tự sáng tác/Nguồn Web2, ngôn ngữ gốc, thể loại chuẩn, số bản dịch) và nút "Đăng tin tuyển dịch giả mới". Không có luồng ứng tuyển truyện người khác ở đây.
- Mỗi ngôn ngữ đích chỉ có đúng 1 dịch giả chính thức; thẻ bản dịch hiện dịch giả, tiến độ chương, doanh thu mở khóa giữ 90 ngày và cảnh báo tố cáo dịch máy/sơ sài/lệch nghĩa để tác giả xem xét chấm dứt hợp đồng (không hoàn tiền mở chương, không phát sinh INK).
- Hàng chờ 30 ngày: mỗi ứng viên giữ nguyên 100% kết quả đánh giá trước đó (điểm, nhận xét sát nghĩa/xưng hô/sắc thái, bài test) và cọc 200 INK. Tác giả chọn trực tiếp từ hàng chờ; khi chốt, cọc 200 INK của người được chọn được chốt một lần (phân bổ công đánh giá theo tỷ lệ), không trừ ví tác giả, không in INK mới.
- Mốc 30 ngày áp cho cả ứng viên đang chờ tác giả chốt lẫn ứng viên đã vào hàng chờ: quá hạn thì tự rời hàng chờ và được hoàn đủ 200 INK vào số dư khả dụng, thẻ hiện "Còn N/30 ngày" và nút quét hạn của ngăn mô phỏng xử lý cả hai trạng thái. Hết hàng chờ: khóa nút chọn và bắt buộc mở form đăng tin tuyển mới kèm bài test theo định dạng đã khóa — NOVEL chọn đoạn/chương 200–500 từ; COMIC kiểm tra chuẩn kích thước ảnh, chọn đúng chương và đúng 10 ảnh (khác 10 bị chặn), cấm tác giả tự ứng tuyển truyện của mình.
- Mã: `scripts/creator_translation_engine.gd` (hàm thuần), `scripts/author_translation_data.gd` (dữ liệu mẫu), `scripts/recruitment_flow_state.gd` (quét hạn + hoàn cọc), giao diện `scripts/mobile/creator_translation_screen.gd` nối vào `scripts/mobile/m_studio.gd`; kiểm thử `tests/creator_translation_smoke.gd` (133 check).

## Thống kê lượt đọc & Đọc nhiều nhất

- Mỗi bộ truyện lưu tổng lượt đọc = lượt đọc bản gốc + lượt đọc các bản dịch đã xuất bản; trang truyện tách riêng hai phần kèm tỷ lệ và giữ tỷ giá 100 INK = 1 Pi.
- Mục Đọc nhiều nhất nằm ngay dưới Top Stake ở Khám phá, xếp giảm dần theo tổng lượt đọc và hiện hạng, tên truyện, tác giả, nhãn Tự sáng tác / Nguồn Web2 cùng tổng lượt.
- Chống trùng: cùng một người đọc lại cùng chương và cùng phiên bản trong 120 giây chỉ tính một lượt. Lượt đọc chỉ phục vụ xếp hạng, không phát sinh INK thưởng; tổng được lưu cùng hồ sơ trong netchu_save.json.

## Khám phá InkBay: thẻ 5 dòng & 8 thể loại

- Header gọn: logo InkBay, INK khả dụng kèm tỷ giá 100 INK = 1 Pi và ô tìm truyện/tác giả; số dư chỉ hiện một lần ở đây.
- Bộ lọc định dạng Tất cả / Truyện chữ / Truyện tranh, đúng 8 thể loại chuẩn và bộ lọc Ngôn ngữ bản dịch (Tất cả ngôn ngữ + các ngôn ngữ đã có bản dịch xuất bản trong danh mục); thể loại cũ (Trinh thám, Kỳ ảo, Khoa học viễn tưởng...) được gộp về nhóm chuẩn, mọi bộ lọc giao nhau và áp cho cả ba khu vực, có nút Xóa lọc.
- Mọi thẻ truyện dùng chung 5 dòng: định dạng (NOVEL/COMIC) + nguồn (Tự sáng tác/Nguồn Web2) + ngôn ngữ gốc; tên tối đa 2 dòng; tác giả + thể loại chuẩn; tổng INK stake + tổng lượt đọc hợp lệ; số bản dịch đã xuất bản.
- Thứ tự bắt buộc: Top Stake (INK cao nhất) → Đọc nhiều nhất (lượt đọc hợp lệ) → Khám phá & Đề cử; chạm thẻ mở Chi tiết truyện với Lưu truyện, Stake (cấm tự stake) và Cộng đồng.
- Chỉ đọc số liệu, không in INK ở bất kỳ thao tác xem, tăng lượt đọc hay xếp hạng nào.
- Mã: `scripts/explore_types.gd`, `scripts/explore_ranking_engine.gd`, `scripts/explore_story_card.gd`, `scripts/mobile/m_explore.gd`; kiểm thử `tests/explore_smoke.gd`.

## Tủ sách InkBay: Đã lưu / Đang đọc / Đã Stake / Vai trò

- Header Tủ sách: tiêu đề, dòng "N đã lưu · N đang đọc · đồng bộ theo tài khoản", pill INK khả dụng kèm "~X Pi · 100 INK = 1 Pi" (chạm mở Ví); ô tìm truyện/tác giả luôn hiện; lọc định dạng Tất cả / Truyện chữ (NOVEL) / Truyện tranh (COMIC), lọc ngôn ngữ bản dịch và sắp xếp (gần nhất / mới cập nhật / nhiều chương mới / tên A–Z).
- Khối "Đọc tiếp gần nhất" ghim tác phẩm đọc dở: tiến độ chương, ngôn ngữ đang đọc (Bản gốc hoặc Tiếng Anh/Tiếng Trung...), số chương mới chưa đọc và nút Đọc tiếp / Mở khóa Ch.N. Phiên bản đọc được lưu trong tiến độ (`edition`) nên Đọc tiếp mở đúng bản dịch đang đọc.
- Bốn tab: `Đã lưu` (bỏ lưu nhanh, mở Chi tiết · Cộng đồng), `Đang đọc` (truyện đã phát sinh lượt đọc hợp lệ, ưu tiên gần nhất), `Đã Stake` (chỉ truyện người dùng đã stake, hiện INK đã stake, chặn tự stake truyện mình), `Vai trò` (Tác giả/Dịch giả). Tab cũ `all`/`unlocked` được chuẩn hóa về `Đã lưu` để không vỡ trạng thái sẵn có.
- Thẻ truyện trong tủ giữ đúng 5 dòng chuẩn của hệ thống: NOVEL/COMIC + Tự sáng tác/Nguồn Web2 + Gốc · ngôn ngữ, tên tối đa 2 dòng, tác giả · thể loại chuẩn, tổng INK stake + tổng lượt đọc, số bản dịch; thêm dòng tiến độ (chương/trang, ngôn ngữ) hoặc INK đã stake theo tab.
- Tab Vai trò: thẻ Tác giả nêu rõ độc giả không bị khóa Sáng tác, huy hiệu tự bật khi đăng tác phẩm kèm ký quỹ 1.000 INK / 90 ngày, liệt kê truyện đã đăng (nguồn, ngôn ngữ gốc, dòng ký quỹ "hoàn dd/mm/yyyy") và nút Mở Sáng tác / Đăng truyện mới; thẻ Dịch giả nêu cọc 200 INK, tối đa 1 dịch giả/ngôn ngữ, hàng chờ 30 ngày hoàn đủ 200 INK, cấm tự dịch truyện của mình, liệt kê dự án dịch kèm tiến độ và nút Mở Trung tâm Dịch giả. Hai nút này luôn bấm được vì Sáng tác và Trung tâm Dịch giả không khóa theo vai.
- Mọi số liệu đọc từ tài khoản đang đăng nhập (đã lưu, đang đọc, tiến độ, stake, truyện sở hữu, job dịch); mở tủ, đọc tiếp, lưu/bỏ lưu hay chuyển tab không phát sinh INK.
- Mã: `scripts/library_engine.gd` (hàm thuần: chuẩn hóa tab, lọc/sắp xếp, đếm chương mới, tổng stake đang chạy, tổng hợp vai trò), `scripts/mobile/m_library.gd` (`MLibraryView`); kiểm thử `tests/library_smoke.gd` (51 check) trong bộ `tests/run_comic_smoke.gd`.

## Trung tâm tố cáo & phân xử

- Mở từ Ví → Kiếm INK → Trung tâm tố cáo, hoặc từ thẻ Kiểm duyệt viên ở Hồ sơ. Bốn tab: Vụ việc, Ca của tôi, Cấp bậc, Sổ cái.
- Ba nhóm lỗi: Nội dung cấm, Đạo nhái, Vi phạm bản quyền. Người tố cáo cọc 20 INK (0,20 Pi), tối đa một lượt cho mỗi tài khoản trong cùng vụ; người tố cáo trong vụ không được tự bỏ phiếu.
- Cửa sổ gom tính từ lượt tố cáo hợp lệ đầu tiên và kéo dài 30 ngày. Đủ 5 độc giả khác nhau (mỗi tài khoản một lượt) thì mở ngay phễu Cấp 1; chưa đủ thì giữ trạng thái "Đang gom tố cáo (X/5 độc giả)" và khóa 20 INK mỗi người. Quá 30 ngày vẫn chưa đủ 5 độc giả thì đóng cửa sổ và hoàn 100% cọc 20 INK cho từng người.
- Phễu Cấp 1 mở 48 giờ cho mọi kiểm duyệt viên hợp lệ (không huy hiệu Tác giả/Dịch giả, không phải người tố cáo trong vụ). Cần tối thiểu 10 phiếu hợp lệ, mỗi người một phiếu. Hết 48 giờ mà chưa đủ 10 phiếu thì tự gia hạn đúng một lần thêm 48 giờ, giữ phiếu đã bỏ; hết lần gia hạn vẫn thiếu phiếu thì gỡ vụ khỏi danh sách hoạt động, hoàn cọc 20 INK cho người tố cáo và hoàn 100% cọc kiểm duyệt, không chốt vi phạm.
- Đạt >= 90% đồng thuận vi phạm (có trọng số) là kết quả sơ bộ được chấp thuận; hệ thống gửi toàn bộ hồ sơ, nhóm lỗi, bằng chứng và tỷ lệ đồng thuận cho tác giả, chưa chia INK ở bước này.
- Tác giả khiếu nại bằng cọc 100 INK kèm lý do và bằng chứng phản biện. Nếu chưa có Cấp 2, hồ sơ gửi ngẫu nhiên cho 50% kiểm duyệt viên Cấp 1 hợp lệ; nếu đã có Cấp 2 và Cấp 3 thì chuyển lên Cấp 2 & Cấp 3 xét lại.
- Chỉ độc giả thuần túy (không huy hiệu Tác giả/Dịch giả) được kiểm duyệt và xét lên/hạ cấp. Người có huy hiệu bị khóa ca kèm lý do; nếu nhận huy hiệu giữa chừng thì chuyển LOCKED_CONFLICT_OF_INTEREST, ngừng nhận ca mới nhưng được hoàn tất ca đang mở.
- Danh tính kiểm duyệt viên luôn ẩn: lưu trình chỉ hiện mã theo tầng/phiên (C1-A7F, C2-M3K, C3-X9P) kèm cấp bậc và trọng số 1,0x / 1,25x / 1,5x. Hệ thống nội bộ ánh xạ mã về tài khoản thật để tính độ chính xác và trả INK.
- Ba cấp bậc kiểm duyệt: Cấp 1 Tập sự (1,0x), Cấp 2 Tin cậy (1,25x), Cấp 3 Tinh hoa (1,5x). Lên Cấp 2 cần >= 15 ca, độ chính xác >= 80% (cả 15 ca gần nhất), đúng hạn >= 90%, không vi phạm 14 ngày. Lên Cấp 3 cần >= 35 ca (tối thiểu 15 ca ở Cấp 2), độ chính xác >= 88% (15 ca gần nhất >= 86%), đúng hạn >= 95%, không bị hạ cấp 30 ngày.
- Hạ cấp sau tối thiểu 10 ca ở cấp hiện tại: Cấp 3 → Cấp 2 khi 15 ca gần nhất < 82% hoặc tổng thể < 84%; Cấp 2 → Cấp 1 khi 15 ca gần nhất < 75% hoặc tổng thể < 76%. Bỏ lỡ 2 ca liên tiếp thì tự tắt nhận ca 24 giờ (AUTO_PAUSED_24H).
- Cọc tác phẩm 1.000 INK (10 Pi) giữ theo chu kỳ 90 ngày, hoàn đủ nếu không có vi phạm đúng.
- Vi phạm: tịch thu 1.100 INK khi có cọc khiếu nại (1.000 + 100), hoặc 1.000 INK khi tác giả không khiếu nại. Chia 20% cho người tố cáo đúng (chia đều, kèm hoàn 20 INK cọc gốc mỗi người) và 80% cho kiểm duyệt viên chấm đúng theo trọng số cấp bậc (kèm hoàn 100% cọc kiểm duyệt). Công thức: 800 × W_i / ΣW (hoặc 880 × W_i / ΣW khi có khiếu nại). Phiếu sai mất cọc.
- Không vi phạm: cọc tác phẩm giữ tiếp 90 ngày, hoàn 100 INK cọc khiếu nại nếu có; cọc tố cáo sai không đủ căn cứ và được xử lý theo sổ cái, chia cho phiếu Không vi phạm đúng.
- Phần lẻ làm tròn chuyển quỹ xử lý hệ thống; tuyệt đối không in thêm INK, mọi khoản chia chỉ lấy từ cọc đã khóa. Hiển thị quy đổi 100 INK = 1 Pi ở mọi bảng kê.
- Bảng mô phỏng cho phép thêm từng độc giả tố cáo, đủ 5 độc giả mở phễu, tua quá 30 ngày để hoàn cọc, tua 48 giờ để thấy lần gia hạn duy nhất hoặc gỡ vụ thiếu phiếu, ép Cấp 1 đạt >= 90%, gửi khiếu nại 100 INK, chạy xét lại 50% Cấp 1 hoặc Cấp 2 & 3, và chốt vi phạm để xem ngay bảng chia 1.100 INK. Dữ liệu lưu tại user://report_center.json; hồ sơ cấp bậc tại user://moderator_rank.json.

## Ví Pi & INK

- Ví tách bạch bốn nhóm dòng tiền: số dư khả dụng (kèm Tip cộng ngay), doanh thu mở khóa bản dịch khóa 90 ngày, cọc tác phẩm 1.000 INK / 90 ngày và cọc tố cáo 20 INK / 30 ngày, cọc khiếu nại 100 INK, cùng Stake INK hoàn 100% gốc. Mọi thẻ đều hiện quy đổi 100 INK = 1 Pi.
- Tổng tài sản chỉ còn hai nút hành động `Nạp INK` và `Rút Pi về ví của tôi`; bảng ngay dưới tách bạch INK khả dụng với INK đang bị khóa (ký quỹ 90 ngày, doanh thu bản dịch, cọc ứng tuyển dịch giả, cọc tố cáo/khiếu nại, stake) và nêu rõ khoản khóa không thể rút. Các lối Tip, Stake, Khoản cọc, Sổ cái, Quy đổi INK không còn nằm trong cụm nút này.
- Rút Pi: tối thiểu 10 INK và tối đa bằng INK khả dụng; 100 INK = 1 Pi, phí rút cố định 0,01 Pi, thực nhận = Pi quy đổi - 0,01 Pi. Xác nhận chỉ trừ INK khả dụng, không in thêm INK, không đụng khoản khóa; yêu cầu ghi ngay vào Lịch sử Nạp & Rút ở trạng thái Đang chờ xử lý (mô phỏng, chưa gửi on-chain).
- Lịch sử Nạp & Rút nằm ngay dưới Tổng tài sản với bộ lọc `Tất cả` / `Nạp INK` / `Rút Pi`; mở từng giao dịch để xem INK đã nạp/rút, Pi quy đổi, phí 0,01 Pi, Pi thực nhận, thời gian, mã giao dịch và trạng thái Hoàn thành / Đang chờ xử lý / Thất bại / Hoàn lại.
- Doanh thu bản dịch chỉ chuyển sang khả dụng khi hết 90 ngày sạch vi phạm. Nếu bản dịch bị kết luận VI PHẠM, áp dụng Phương án A: hủy chuyển sang khả dụng và hoàn đúng phần INK độc giả đã trả để mở khóa (chia theo tỉ lệ tiền mỗi người đã trả, phần lẻ dồn về người đầu tiên), ghi từng dòng hoàn vào sổ cái; không in thêm INK.
- Cọc tố cáo: đủ 5 độc giả khác nhau trong 30 ngày thì mở phễu; quá 30 ngày chưa đủ thì đóng cửa sổ và hoàn 100% cọc 20 INK cho từng người.
- Cọc khiếu nại 100 INK: thắng kiện hoàn đủ 100 INK và giữ nguyên ký quỹ 90 ngày; thua kiện thì tịch thu tổng 1.100 INK.
- Chia quỹ khi vi phạm: 20% (200 hoặc 220 INK) chia đều người tố cáo đúng kèm hoàn 20 INK cọc gốc mỗi người; 80% (800 hoặc 880 INK) chia kiểm duyệt viên chấm đúng theo trọng số 1,0x / 1,25x / 1,5x kèm hoàn 100% cọc kiểm duyệt. Chia bằng đơn vị cent, phần lẻ cấp cho số dư lớn nhất để tổng luôn khớp quỹ.
- Stake INK chỉ cho tác phẩm của người khác (tự stake bị chặn), hoàn đúng 100% gốc khi hết kỳ hoặc rút hợp lệ, không lãi.
- Người có huy hiệu Tác giả hoặc Dịch giả bị khóa quyền kiểm duyệt; ví hiển thị băng cảnh báo xung đột lợi ích nhưng vẫn quản lý dòng tiền bình thường.
- Sổ cái lọc theo Khả dụng & Tip / Khóa 90 ngày / Cọc & Khiếu nại / Chia thưởng 20%-80% / Stake INK, mỗi dòng ghi INK, Pi và mã ẩn danh kiểm duyệt viên khi liên quan phân xử.
- Dữ liệu demo lưu tại user://wallet_vault.json; nút "Đặt lại kịch bản ví mẫu" trong bảng mô phỏng khôi phục toàn bộ số dư và lịch sử mẫu.

## Đánh giá ngôn ngữ bản địa

- Màn hình `NativeLanguageAssessmentScreen` (Mở từ Hồ sơ) gồm thẻ hồ sơ thẩm định, bài thi động, phiếu phân tích kết quả, vòng xoay ngân hàng đề và bảng mô phỏng.
- Bài thi 10 câu / 15 phút, ba phần trọng số 40% sắc thái – 35% so sánh bản dịch – 25% vi phạm & tự luận dịch 80–120 từ, kèm 3 câu bắt buộc (bẫy dịch máy, bẫy thiếu bằng chứng, nguyên tắc khách quan).
- Chống trùng lặp: engine ưu tiên câu ít phơi sáng, loại biến thể đã gặp (`seenQuestionIds`), xáo phương án bằng seed riêng và gắn cờ câu có tỷ lệ đúng bất thường.
- Phán quyết lai hai tầng: tự động chấm; >= 80% và đúng 100% cổng bắt buộc là ĐẠT; dưới 75% hoặc trượt cổng là CHƯA ĐẠT; 75–79% đủ cổng thì ẩn danh chuyển hội đồng Bậc 2/Bậc 3 (3 phiếu LA-XXX, cần 2/3 đồng thuận). Nộp dưới 90 giây bị gắn cờ quá nhanh.
- Cooldown thi lại 24 giờ sau lần trượt đầu, 72 giờ từ lần thứ hai; bỏ hạn 2 ca liên tiếp tự khóa nhận ca 24 giờ.
- Bậc thẩm định: Bậc 1 khi vượt bài; Bậc 2 cần 25 ca, 88% đồng thuận; Bậc 3 Cấp cao cần 50 ca (25 ca ở Bậc 2), 93%, bài nâng cao. Hạ cấp khi độ chính xác dưới 84% (Bậc 2) hoặc 90% (Bậc 3).
- Chỉ độc giả thuần túy (không huy hiệu Tác giả/Dịch giả) được thẩm định chéo và lên Bậc 2/Bậc 3; hồ sơ mang huy hiệu vẫn làm bài được nhưng bị khóa quyền thẩm định chéo.
- Không phát INK thưởng cho việc đạt bài hay thăng bậc; bậc chỉ mở quyền và trọng số trong các quỹ phân xử có sẵn (100 INK = 1 Pi).
- Dữ liệu demo lưu tại user://language_assessment.json; nút "Đặt lại hồ sơ ngôn ngữ mẫu" khôi phục hồ sơ và ngân hàng đề gốc.

## Hệ thống thiết kế & ngăn Mô phỏng

- Design tokens ở `scripts/ui_tokens.gd` (`UITokens`: màu semantic, khoảng thở, bán kính, cỡ chữ) và component dùng chung ở `scripts/ui_components.gd` (`UI`: card, section, status_pill, countdown, currency quy đổi INK↔Pi, stat, empty_state, notice, rule_note, segmented, tone_button, confirm). `UiKit` giữ bảng màu giấy/mực/son gốc cho control nền.
- Không lặp lại thẻ, nút, pill giống nhau trong từng màn hình: mọi màn hình dùng `UI` + `UITokens`; trạng thái rỗng/khóa/cảnh báo lấy từ cùng một bộ màu semantic.
- Quy tắc dài chỉ nằm ở `scripts/ui_rules.gd` (`UIRules.economy/moderation/assessment`), mở bằng `app.open_rules_sheet(topic)`. Mỗi màn hình chỉ hiện một dòng quy tắc gắn trực tiếp hành động đang làm.
- Toàn bộ nút giả lập thời gian/sự kiện gom vào `SimDrawer` (`scripts/mobile/sim_drawer.gd`): nút nổi nhỏ "◎ N" mở ngăn "Mô phỏng & kiểm thử"; màn hình đăng ký bằng `app.set_sim_groups(self, groups)`. Ngăn có nhóm "Vai thử nghiệm" để đổi tài khoản và kiểm tra khóa xung đột lợi ích Tác giả/Dịch giả.
- Ví Pi & INK là nơi duy nhất liệt kê chi tiết số dư, cọc, khóa 90 ngày, chia 20%/80% và sổ cái; các màn hình khác chỉ hiện số dư tóm tắt kèm nút mở Ví.
