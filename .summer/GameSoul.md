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

Ứng dụng khởi động sạch: `content/library.json` chỉ `{"stories": []}`, `content/comics.json` giữ mỗi `version` + `image_spec`, không còn tác giả hư cấu (Hạ Vũ, Trần Mộc, Linh San, Đỗ Nam), 8 truyện hay nội dung trợ lý viết. Mọi truyện thật do chính người dùng/SIM tạo qua luồng Đăng truyện. Cơ chế thử vai nằm trong `SimulationLabState` (35 tài khoản) và bộ fixture `tests/data/seed_library.json` + `tests/data/seed_comics.json` phục vụ smoke, không nạp vào app.

## Ngôn ngữ giao diện

- Hồ sơ có bộ chọn ngôn ngữ giao diện: 12 ngôn ngữ phổ biến ghim đầu (en, vi, zh, es, hi, ar, fr, pt, ru, ja, ko, id) đổi ngay lập tức; mọi ngôn ngữ khác trên thế giới nằm dưới ô tìm kiếm ISO/Anh/bản ngữ, gắn nhãn "Bản dịch AI" và phải qua hộp thoại cảnh báo nền PINE với đúng 2 lựa chọn: dùng bản dịch AI, hoặc chuyển sang English (en).
- Ba lớp ngôn ngữ tách biệt: `appLanguage` (nhãn giao diện) ≠ `nativeLanguage`/chứng chỉ ≠ `originalLanguage`/`targetLanguage` của truyện. Đổi giao diện không đổi ngôn ngữ bản địa, không in thêm INK.
- Khóa thiếu luôn rơi về bản tiếng Anh; cache bản dịch lưu trong settings `ui_translation_cache` theo khóa `mã:2`. Mã nguồn: `scripts/world_ui_languages.gd`, `scripts/ai_ui_translator.gd`, `scripts/ui_language_glossaries.gd`, `scripts/mobile/ui_language_sheet.gd`, `scripts/mobile/ai_translation_warning_sheet.gd`.

## Chương trình tác giả

- Mỗi bộ truyện ký quỹ đúng 1.000 INK một lần duy nhất khi xuất bản lần đầu, giữ 90 ngày; không có vi phạm đúng thì hoàn đủ 1.000 INK khi hết chu kỳ. Sửa truyện, kể cả sau khi đã hoàn cọc, không bao giờ thu lại 1.000 INK.
- Đăng tác phẩm lần đầu kích hoạt Huy hiệu Tác giả và đóng ngay quyền nhận ca kiểm duyệt mới (LOCKED_CONFLICT_OF_INTEREST); ca đang mở được hoàn tất. Tác giả không tự stake vào truyện của mình.
- Nguồn gốc tác phẩm: viết lần đầu, hoặc đã đăng song song Web2 & Web3 kèm mã xác minh chính chủ đặt trong mô tả tài khoản Web2 để nhận nhãn "Đã xác thực tác giả gốc".
- Bị tố cáo: Trung tâm tố cáo của một ngôn ngữ chỉ mở khi có ≥ 20 kiểm duyệt viên chứng chỉ đơn ngữ ACTIVE cho ngôn ngữ đó; chưa đủ thì đơn treo "chờ mở Trung tâm", chưa thu cọc, tự kích hoạt khi đạt ngưỡng. Số người tố cáo không giới hạn; đủ 5 độc giả khác nhau trong 30 ngày là vụ vào hội đồng mù Cấp 1 (24h/suất), người thứ 6 trở đi vẫn tố cáo được vào cùng vụ; >= 90% đồng thuận thì nhận hồ sơ chi tiết và có quyền khiếu nại bằng cọc 100 INK.
- Khiếu nại được xét lại ở Cấp 2 & Cấp 3 (hoặc 50% Cấp 1 nếu chưa có Cấp 2). Thắng: giữ chu kỳ 90 ngày và hoàn 100 INK. Thua hoặc không khiếu nại: tịch thu 1.100 INK (có khiếu nại) hoặc 1.000 INK, cộng cọc bên sai (tố cáo sai, phiếu kiểm duyệt sai) nhập quỹ, chia 20% / 80% theo Trung tâm tố cáo.
- Tác giả vẫn nhận 88% doanh thu và Tip trong thời gian ký quỹ.
- "Sửa truyện" mở trực tiếp ở mọi trạng thái hợp lệ: đang khóa 90 ngày (mốc hoàn cọc giữ nguyên) hoặc đã hoàn cọc (không đặt cọc lại). Định dạng NOVEL/COMIC vẫn khóa sau xuất bản, không có bài test khi sửa.
- Truyện đang bị tố cáo (NOTICE/APPEAL hoặc hồ sơ còn mở): tạm khóa chỉnh sửa nội dung và hướng dẫn Khiếu nại ngay trên Tổng quan với cọc 100 INK.
- Truyện bị kết luận vi phạm: tự động xóa khỏi ứng dụng (kể cả bản lưu cũ khi mở app), giữ bản ghi ký quỹ "Thu hồi quỹ (truyện bị tố cáo thành công)" và phạt tác giả 10 ngày không được đăng truyện mới; sửa truyện hiện có vẫn được phép.
- Mã thuần: `scripts/escrow_status_engine.gd`, `scripts/story_edit_gate_engine.gd`, `scripts/violation_penalty_engine.gd`; kiểm thử `tests/escrow_once_smoke.gd` (39 checks) phủ ký quỹ 1 lần, sửa sau hoàn cọc, khóa khi bị tố cáo và phạt 10 ngày.

## Chương trình dịch giả

- Ba cấp: Cộng tác viên (hồ sơ + bản dịch thử), Dịch giả Chính thức (1 truyện được duyệt, 10 chương tốt, huy hiệu + chia doanh thu), Trưởng nhóm/Hiệu đính (3 truyện chất lượng cao, uy tín top ngôn ngữ, được hiệu đính và lập nhóm).
- Hai kênh vào: tác giả đăng tin tuyển theo ngôn ngữ (tỷ lệ chia, nhịp chương, ghi chú văn phong) và độc giả tự ứng tuyển trên trang truyện đang cho phép dịch.
- Phễu 3 lớp: hồ sơ + bản dịch thử 500–800 từ (kèm Story Glossary, cảnh báo dán nhanh) → hội đồng bản ngữ chấm ẩn danh 3 tiêu chí 1–5 sao, nhận xét ≥ 20 ký tự → tác giả duyệt trên Thẻ báo cáo thẩm định.
- Chống đánh giá ẩu: lượt chấm chỉ hợp lệ khi lệch tối đa ±1,5 so với mặt bằng, tối đa 5 lượt/ngày, hợp lệ +2 điểm đóng góp. Phiên tự chốt ở 10 lượt hợp lệ hoặc 48 giờ với tối thiểu 3 lượt.
- Thẻ thẩm định gồm cấp dịch giả, số truyện, tỷ lệ bỏ dở, điểm cộng đồng, thuật ngữ, cảnh báo dịch máy và nhận xét tiêu biểu đã dịch sang tiếng Việt. Duyệt = cấp quyền dịch + hợp nhất bản thử vào Chương 1; từ chối = mở lại cho ứng viên khác.
- Không gian dịch: trình song song bản gốc khóa và bản dịch, gợi ý thuật ngữ, đếm từ, chế độ bong bóng thoại webtoon. Khóa độc quyền 14 ngày; bỏ dở 21 ngày thì mở tiếp nhận từ chương chưa dịch, doanh thu chương cũ vẫn thuộc dịch giả cũ.
- Chia 70% tác giả · 20% dịch giả · 10% nền tảng trên mỗi giao dịch của phiên bản ngôn ngữ. Bảng điều khiển có tiến độ chương, độc giả, doanh thu tích lũy, lịch sử đối soát và rút về ví.
- Độc giả bôi đen câu sai trong bản dịch để báo lỗi; khi dịch giả xác nhận, bản dịch cập nhật và người báo đúng nhận +1 điểm đóng góp.
- Dữ liệu demo "Kẻ Săn Ký Ức", 3 dự án dịch và 4 hồ sơ ứng viên cùng `translator_demo_reset()` đã xóa theo đợt khởi động sạch 2026-12-03; cơ chế chợ dịch chỉ kiểm chứng qua fixture trong `tests/`.

## Trung tâm dịch thuật (cọc 200 INK & hàng chờ 30 ngày)

- Bộ lọc khóa cứng theo Chứng chỉ Dịch giả ACTIVE: chỉ hiện đơn đúng cặp ngôn ngữ; đơn sai cặp bị gom vào thẻ khóa kèm lý do.
- Tác giả có chứng chỉ vẫn được ứng tuyển dịch truyện của tác giả khác. Đơn thuộc chính tác phẩm của mình bị đánh dấu "Tác phẩm của bạn" và khóa nút; engine kiểm tra `job.author_id === currentUser.id` trước mọi bước nên không gửi bài và không khóa 200 INK.
- Nộp bài: trừ đúng 200 INK từ số dư khả dụng sang ESCROW, mở phiên đánh giá mù 10 ngày; quỹ phiên = 200 INK cọc ứng viên cộng 2 INK mỗi lượt, chia cho phiếu hợp lệ theo trọng số tầng (Tầng 1 · 1000‰, Tầng 2 · 1500‰), phần dư vào "Quỹ dư đối soát". Chỉ ứng viên được tác giả chấp nhận mất 200 INK (chi trả hội đồng bản ngữ); tài khoản được nhận bật `hasTranslatorBadge`.
- Mỗi tác phẩm + cặp ngôn ngữ nhận duy nhất 1 dịch giả. Ứng viên còn lại chuyển `WAITLISTED_30D`; hết 30 ngày tự rời danh sách (`EXPIRED_REMOVED`) và hoàn đủ 200 INK về số dư khả dụng, ghi rõ trên Ví Pi & INK.
- Huy hiệu Tác giả hoặc Dịch giả khóa kiểm duyệt/thẩm định chéo: `role_allows("moderate")` chỉ true khi vai Độc giả và `reviewer_conflict_reason()` rỗng. Tác giả đã có chứng chỉ vào thẳng Trung tâm dịch thuật, giữ nguyên huy hiệu.
- Hợp đồng dịch khóa doanh thu mở khóa 90 ngày (Tip dùng ngay), cấm tự stake vào bản dịch của mình; vi phạm chất lượng không hoàn tiền mở chương và gửi hồ sơ cho tác giả quyết định.
- Kiểm thử: `tests/translator_marketplace_smoke.gd` cho hàm thuần và `debug_recruitment_smoke()` cho toàn bộ luồng cọc/duyệt/hàng chờ trên ví tạm.

## Trung tâm dịch thuật — góc nhìn Độc giả & Dịch giả

- Màn hình `TranslatorPortalScreen` mở riêng khi bấm nút "Vai trò Dịch giả/Độc giả" ở tab Dịch thuật (không dàn trang bên dưới hai nút vai trò); luồng quản lý của Tác giả vẫn nằm ở Sáng tác › Dịch thuật. Ba tab đúng thứ tự **Tuyển dụng (mặc định) → Phụ trách → Thống kê**.
- Bảng màu kế thừa đúng token màn Sáng tác: giấy ấm `UiKit.PAPER`, thẻ `UiKit.SURFACE`/`UiKit.PAPER_2`, viền `UiKit.LINE`, chữ mực `UiKit.INK`, đỏ son `UiKit.ACCENT` cho kicker/tab/CTA như Sáng tác, vàng ánh kim `UiKit.GOLD` **chỉ** cho số tiền INK/Pi, thanh tiến độ và chỉ số; thẻ tổng Thống kê dùng `UiKit.PINE` như thẻ ký quỹ ở Sáng tác; không còn mã navy rời rạc.
- Header: nút quay lại "‹ Dịch thuật", kicker `TRANSLATOR PORTAL` đỏ son + tiêu đề 27 giống `_studio_head()`, huy hiệu Dịch giả, các cặp ngôn ngữ có chứng chỉ `ACTIVE`, nút mở Chứng chỉ Dịch giả và chip ngôn ngữ giao diện EN/VI. Ba tab nằm trong khối segmented `PAPER_2`/`LINE` giống `_tabs()` của Sáng tác (chip active đỏ son, chữ `#fff8f2`). Mặc định English, đồng bộ `app_language` chọn ở Hồ sơ; tách hẳn `nativeLanguage` của người dùng và `originalLanguage` của từng bộ truyện.
- Chứng chỉ theo TỪNG ngôn ngữ: người dùng thi đánh giá ngôn ngữ cho nhiều ngôn ngữ (`en`, `vi`, `ja`, `ko`, `zh`, `fr`) và mỗi ngôn ngữ `L` chỉ mở bài thi/cấp chứng chỉ Dịch giả `L→vi` khi bài đánh giá của chính `L` đạt `ACTIVE`. `NOT_STARTED` hiện nút điều hướng nhanh "Thi chứng chỉ ngôn ngữ … →" sang bài thi của `L`; `PENDING_REVIEW` khóa mở lại bài thi và ghi rõ đang chờ xét duyệt. Cổng thuần nằm ở `ValidateTranslatorCertEligibility.language_gate/evaluate`, được áp ở cả `TranslatorCertState.can_start` lẫn `ValidateTranslationEligibility.evaluate` (sau rào tự dịch, trước rào chứng chỉ). Hồ sơ cũ đã đạt bài đánh giá được nạp `ACTIVE` cho ngôn ngữ đánh giá mặc định `vi`; người mới bắt đầu trống. Màn Đánh giá ngôn ngữ có dải chọn ngôn ngữ (6 chip trạng thái) và thẻ thi hiển thị đúng ngôn ngữ đang chọn. Ba lớp ngôn ngữ tách bạch: `appLanguage` (giao diện), `languageCode/nativeLanguage` (bài thi, chứng chỉ, nhiệm vụ kiểm duyệt), `originalLanguage → targetLanguage` (truyện và slot dịch).
- Tuyển dụng (`MTranslatorView`): hiện MỌI tin đang mở của mọi tác giả, kèm ô tìm kiếm, chip ngôn ngữ đích và định dạng NOVEL/COMIC. Tin chưa khớp chứng chỉ vẫn hiển thị nhưng ghi rõ "Không thể nhận nhiệm vụ này: cần Chứng chỉ Dịch giả ACTIVE đúng chiều nguồn→đích …", kèm "Bạn đang có: …" và "Hồ sơ chưa được gửi và 200 INK chưa bị khóa."; nút nhận bị khóa. Bộ lọc hai chip **Tất cả tin / Có thể nhận**: "Có thể nhận" chỉ giữ tin `Portal.row_can_accept` (chưa tự sở hữu, chưa có dịch giả, chưa ứng tuyển, đúng chứng chỉ); tin đã gửi hồ sơ hoặc ngôn ngữ đã có dịch giả cũng bị loại khỏi danh sách nhận. Áp đủ 3 rào chắn ở cả UI lẫn hàm xử lý qua `ValidateTranslationEligibility.evaluate`: không tự dịch truyện của chính mình; bắt buộc chứng chỉ `ACTIVE` (PENDING_REVIEW và NOT_STARTED bị chặn); độc quyền 1 dịch giả/1 ngôn ngữ/1 truyện (`taken_keys_from` bỏ qua hợp đồng `ENDED_STORY_DELETED`). Bấm ứng tuyển luôn kiểm lại cổng trước khi mở form.
- Đặt cọc đúng 200 INK từ INK khả dụng để vào Hàng chờ 30 ngày; kết quả đánh giá đã lưu giữ nguyên, hết 30 ngày tự hoàn đủ 200 INK về số dư khả dụng.
- Phụ trách: từng bộ truyện kèm cặp ngôn ngữ, tỷ lệ chia INK mở khóa chương (hợp đồng → hub dịch của tác giả → tỷ lệ tác giả đặt trong tin tuyển 10–80%; chưa chốt tỷ lệ thì chặn mở khóa), tiến độ chương đã dịch, cảnh báo bản dịch đang bị tố cáo, nhãn truyện đã bị xóa và nút "Mở trình dịch" mở đúng định dạng khóa NOVEL/COMIC. NOVEL có ô soạn và đếm từ; COMIC kiểm chuẩn kích thước trang trước khi nộp; không kèm bài test, không có audio.
- Đúng CHIỀU: tin EN→VI chỉ nhận chứng chỉ `en->vi`; `vi->en` bị chặn (và ngược lại). `TranslatorMarketplaceEngine.job_matches_oriented/job_matches_cert` so khớp cặp có hướng; `validate_deposit` trả `cert_mismatch`; UI và hàm mở form đều tính lại từ `original_language`/`language` của tin, không tin cờ `cert_ok` cũ.
- Thống kê: thẻ tổng quan tổng INK thu nhập dịch (kèm Pi theo 100 INK = 1 Pi) và tổng lượt mở khóa chương bản dịch; chi tiết từng bộ truyện gồm tên, tác giả, cặp `originalLanguage → targetLanguage`, tỷ lệ chia hợp đồng, số lượt mở khóa, INK thực nhận tách riêng phần mở chương và Tip của bản dịch, cùng trạng thái hợp đồng.
- Bố cục Thống kê: 4 thẻ số liệu nằm trong `HFlowContainer` tên `CreatorStatsGrid` (2 thẻ/hàng ở 354 px), nhãn tự xuống dòng (`AUTOWRAP_WORD_SMART`), không cắt ellipsis; đã đo 0 lỗi tràn viền với 12 ngôn ngữ giao diện. Tiêu đề cổng đưa nút "Cách hoạt động" lên hàng trên nên Übersetzungszentrum / Центр переводов không bị bẻ giữa chữ; nhãn danh sách tuyển dụng của tiếng Thái ngắt theo ký tự vì tiếng Thái không có khoảng trắng giữa từ.
- Số liệu Thống kê chỉ đọc giao dịch THẬT trong `wallet_vault` (INK độc giả đã chi để mở khóa chương bản dịch × tỷ lệ hợp đồng); Tip chỉ tính khi bản ghi gắn dấu hiệu bản dịch. Không đọc seed `store.translator.earnings/ledger`, không in INK thưởng ở bất kỳ bước nào (nhận diện giá, lưu nháp, nộp chương).
- Tố cáo chất lượng bản dịch đi qua Trung tâm tố cáo: MODERATOR hợp lệ kết luận ĐÚNG VI PHẠM thì dịch giả có 72h Chấp nhận/Khiếu nại (cọc 100 INK). Chỉ khi dịch giả chấp nhận, quá hạn hoặc khiếu nại thua mới chuyển vụ việc về mục Dịch thuật / Sáng tác của tác giả với đủ 2 nút Nhắc nhở và Chấm dứt hợp đồng. Nhắc nhở hoàn 100 INK và giữ hợp đồng; Chấm dứt tịch thu/chia 20% / 80%, mở lại suất dịch và không hoàn tiền mở chương. Không in INK ảo, không audio.
- Mã: `scripts/translator_portal_types.gd`, `scripts/translator_portal_strings.gd`, `scripts/validate_translation_eligibility.gd`, `scripts/validate_translator_cert_eligibility.gd`, `scripts/assessment_types.gd`, `scripts/assessment_state.gd`, `scripts/translator_cert_state.gd`, `scripts/translator_stats_engine.gd`, `scripts/mobile/translator_stats_tab.gd`, `scripts/mobile/assessment_components.gd`, `scripts/mobile/m_assessment.gd`, giao diện `scripts/mobile/m_translator.gd` cùng `m_translator_cert.gd`; kiểm thử `tests/translator_portal_smoke.gd` (197 check), probe chạy thật `tests/translator_direction_probe.gd` (13 check: dựng tin EN→VI trong bộ nhớ, chứng chỉ `vi->en` bị chặn, chip "Có thể nhận" ẩn tin sai chiều) chạy riêng; portal smoke nằm trong `tests/run_comic_smoke.gd`.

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
- Tab Tổng quan chỉ còn thẻ "Ký quỹ tác phẩm" rồi tới "Việc cần xử lý ngay". Thẻ ký quỹ chỉ hiện tổng INK đang ký quỹ (số INK, không quy đổi Pi, không liệt kê từng truyện) và nút "Xem chi tiết" ngay dưới. Đã bỏ hẳn khối hero "TỔNG QUAN SÁNG TÁC", ba thẻ chỉ số (INK Stake, lượt đọc hợp lệ, INK khóa 90 ngày), danh sách "Tác phẩm đang vận hành", thẻ "Điểm thưởng sáng tác", dòng "Đã xác thực tác giả gốc" và dòng "Kiểm duyệt: …"; tab Tác phẩm giữ nguyên ba thống kê gộp ở đầu tab.
- "Xem chi tiết" mở sheet "Ký quỹ tác phẩm": tổng INK đang khóa, rồi từng bộ truyện với định dạng (NOVEL/COMIC), thể loại chuẩn (gồm thể loại phụ trong bộ 8 chuẩn), nguồn gốc, ngôn ngữ gốc, mức ký quỹ đúng 1.000 INK (kể cả bản ghi đã tịch thu còn deposit_ink = 0 thì lấy `settlement.story_deposit_ink`), tiến độ ngày X/90 và nhãn tình trạng: "Đang khóa ký quỹ — còn X ngày", "Đã xóa truyện — chờ đủ 90 ngày hoàn ký quỹ", "Đã hoàn cọc" (REFUNDED hoặc SAFE đã đủ 90 ngày), "Thu hồi quỹ (truyện bị tố cáo thành công)" (FORFEITED). Sheet tự chạy `process_refunds` để mốc 90 ngày hiển thị đúng.
- Bản ghi ký quỹ lưu kèm `story_meta` (định dạng, thể loại, ngôn ngữ, nguồn) lúc đăng và lúc xóa truyện, nên truyện đã xóa vẫn hiện đủ thông tin trong danh sách chi tiết.
- "Việc cần xử lý ngay" **chỉ hiển thị với tài khoản mang huy hiệu Tác giả** (`store.author_badge_active()`); Độc giả/Dịch giả chưa từng đăng tác phẩm không thấy khối này. Khối có hai nhóm: A — tác phẩm của chính tác giả đang bị tố cáo, mở luồng Khiếu nại ngay (cọc đúng 100 INK từ số dư khả dụng, tuyến Cấp 2 & 3 hoặc 50% Cấp 1, cảnh báo tịch thu 1.100 INK chia 20/80, hoàn INK mở khóa theo Phương án A, thắng thì hoàn 100 INK); B — bản dịch thuộc truyện của tác giả bị tố cáo dịch máy/sơ sài/lệch nghĩa, mở luồng xem xét chấm dứt hợp đồng (không hoàn tiền mở chương, không phát sinh INK).
- Huy hiệu trên tab chỉ đếm việc còn làm được: vụ còn mở khiếu nại + báo cáo chất lượng chờ quyết định; vụ đang xét lại chỉ hiện dòng thông tin.
- Chỉ đọc và tổng hợp số liệu: không cộng, in hay hoàn INK ở bất kỳ thẻ thống kê, khiếu nại hay cập nhật hợp đồng nào.
- Mã: `scripts/creator_overview_engine.gd` (`escrow_detail_rows`), `scripts/creator_overview_state.gd` (báo cáo chất lượng mẫu của Hạ Vũ), `AuthorPublishEngine.story_meta`, giao diện trong `scripts/mobile/m_studio.gd` (`_open_escrow_detail`), lối tắt chat `MStoryDetailView.open_community_only`; kiểm thử `tests/creator_overview_smoke.gd` (117 check) trong `tests/run_comic_smoke.gd`.

## Trình đọc chương

- Giữ nguyên tỷ giá 100 INK = 1 Pi ở mọi giá mở khóa, tip và cọc; không phát sinh INK thưởng.
- Chuyển bản gốc/bản dịch ngay trong trình đọc; bản dịch ghi rõ dịch giả phụ trách.
- Pager chương nằm ngay sau nội dung; khối Ủng hộ & minh bạch đặt dưới pager để đọc liền mạch.
- Tip chuyển thẳng INK cho Tác giả hoặc Dịch giả đang phụ trách phiên bản đang đọc, lưu lịch sử theo người nhận.
- Chỉ người đọc được stake 1–90 ngày; tác giả và dịch giả phụ trách bị khóa. Hết hạn hoàn đúng 100% gốc, điểm stake chỉ mở quyền mua NFT.
- Tố cáo cọc 20 INK, chọn cả bộ truyện hoặc một chương; tố cáo đúng hoàn cọc và nhận 20% từ cọc 1.000 INK của tác phẩm vi phạm, sai thì mất cọc. Ngôn ngữ chưa đủ 20 kiểm duyệt viên ACTIVE thì đơn treo "chờ mở Trung tâm", chưa thu cọc. Vụ việc vào cửa sổ gom 30 ngày; số người tố cáo không giới hạn, đủ 5 độc giả khác nhau là vụ vào hội đồng mù Cấp 1 (24h/suất); người thứ 6 trở đi vẫn tố cáo được vào cùng vụ đang xét.
- Bôi đen & báo lỗi câu dịch chỉ xuất hiện khi đang đọc bản dịch; bản gốc không có khối Bản dịch cộng đồng. Form báo lỗi luôn hiển thị đúng nội dung chương đang đọc.
- Chạm bìa truyện tranh ở Khám phá/Tủ sách mở đúng màn Chi tiết truyện như truyện chữ (không còn về màn Comic Studio demo); hàng chương ghi "N trang ảnh". Trình đọc comic (`scripts/mobile/m_comic_reader.gd`) hiển thị ảnh thật mà tác giả đã đăng theo `chapters[].images`: ảnh có `path` dựng texture từ tệp, ảnh mẫu chỉ có `tone` hiện ô placeholder; chốt "Cuộn dọc"/"Lật trang" theo `comic_reading_mode` trong Hồ sơ; chương khóa INK hiện nút mở khóa ngay trong màn.

## Tác phẩm trong Sáng tác

- Tab Tác phẩm liệt kê đúng truyện của tài khoản đang xem: NOVEL/COMIC (khóa sau xuất bản), Tự sáng tác/Nguồn Web2, ngôn ngữ gốc, thể loại chuẩn, INK Stake, lượt đọc, số bản dịch, chương và trạng thái ký quỹ 1.000 INK / 90 ngày; lọc theo định dạng, 8 thể loại, nguồn và tìm theo tên/tác giả, cập nhật tại chỗ khi đổi chip lọc.
- Đầu tab Tác phẩm: ba thống kê gộp mọi bộ truyện — Tổng số tác phẩm (kèm số bản nháp), Tổng lượt đọc (gốc + bản dịch), INK mở khóa chương (tổng gross độc giả đã trả, đúng cả chương gốc 90/10 và bản dịch chia theo tỷ lệ tin tuyển) — rồi nút "＋ Đăng truyện mới", và không còn thẻ ký quỹ tổng nào phía dưới. Ô tìm kiếm của "Tìm & lọc tác phẩm" ghi "Tìm theo tên truyện", cỡ chữ 12 bằng ô tìm kiếm ở Khám phá. Dòng ký quỹ trong từng thẻ truyện giãn hết bề ngang nên không còn bị co thành cột chữ chạy dọc. Store ghi `unlock_gross_ink` theo tài khoản tác giả, có quy đổi cho bản lưu cũ.
- Nút "Quản lý" trong thẻ truyện mở thẳng sheet "Sửa thông tin truyện"; màn trung gian "Quản lý truyện" đã bỏ. Ba nút Viết chương, Cộng đồng, Xóa giữ nguyên.
- Xóa tác phẩm: hộp xác nhận nêu rõ hoàn 100% cọc tố cáo (và cọc khiếu nại còn giữ) cho từng người, ký quỹ 1.000 INK vẫn khóa đủ 90 ngày rồi mới hoàn; xóa đóng job/hợp đồng dịch và gỡ dữ liệu đọc của truyện, không in INK ảo.
- Mã: `scripts/creator_works_engine.gd` (hàm thuần), `scripts/creator_works_state.gd` (xóa + dòng tiền), `ReportCenterState.refund_reporters_for_deleted_story`, `NetStore.delete_author_story`, giao diện trong `scripts/mobile/m_studio.gd`; kiểm thử `tests/creator_works_smoke.gd` (94 check).

## Viết chương mới — WriteChapterScreen

- Mở từ nút "Viết chương" trong thẻ tác phẩm ở tab Tác phẩm (cả NOVEL lẫn COMIC đều dùng đúng nhãn "＋ Viết chương", không còn "Thêm ảnh chương" riêng cho truyện tranh) và nút "Đăng chương mới" trong ngăn danh sách chương; thay hẳn sheet đăng chương cũ, không còn luồng tải ảnh truyện tranh riêng.
- Đồng bộ màu với giao diện Sáng tác (token `UiKit`): nền giấy PAPER, thẻ SURFACE/PAPER_2, chữ INK, nhãn mục + tab + nút chính đỏ son ACCENT, thẻ ngữ cảnh PINE viền vàng nhạt; vàng GOLD chỉ dành cho số INK/Pi. Màn này không còn bảng màu navy/vàng riêng.
- Thanh ngữ cảnh khóa chỉ đọc: tên truyện, số chương kế tiếp, ngôn ngữ gốc của truyện và định dạng NOVEL/COMIC; nhắc ký quỹ đúng 1.000 INK / 90 ngày chỉ đặt một lần cho mỗi bộ truyện, thêm chương không đặt cọc lại.
- Giá mở chương khởi tạo = `unlockPriceInk` của chương trước (0 nếu chưa có chương; chương số đã xuất bản thì lấy đúng giá hiện tại của chương đó). Tác giả sửa tự do kể cả về 0; chip gợi ý bám theo giá trước (Miễn phí · ½ · 1× · 2×) và bấm chip phải đổi được giá thật. Không ghi đè giá chương cũ, không in thêm INK thưởng khi nhận diện giá, lưu nháp hay xuất bản; `_render` giữ nguyên giá tác giả vừa nhập/chọn thay vì đọc lại ô nhập cũ.
- NOVEL: trình soạn chữ + đếm từ/ký tự. COMIC: lưới trang kiểm chuẩn (rộng ≥ 800 px, cao ≥ 1000 px, tỷ lệ 0.40–1.60, JPG/PNG/WEBP, ≤ 4 MB) với nhãn PASS/FAIL kèm lý do, đổi thứ tự ↑↓, xóa trang, thêm ảnh từ đĩa hoặc 3 trang mẫu.
- Xuất bản chặn khi thiếu tiêu đề, số chương không nối tiếp, thiếu nội dung/trang ảnh, trang COMIC sai chuẩn hoặc truyện đã bị xóa sau tố cáo vi phạm thành công. Không kèm bài test khi đăng hoặc cập nhật chương, không có mã audio.
- Ngôn ngữ giao diện: chỉ đọc `appLanguage` đã chọn ở Hồ sơ (mặc định English); đầu màn chỉ còn nút "‹ Tác phẩm", đã bỏ hẳn hai chip đổi ngôn ngữ EN/VI. Không đổi `nativeLanguage` hay `originalLanguage` của truyện. Số hiển thị theo en (`1,000`, `0.21`) và vi (`1.000`, `0,21`).
- Mã: `scripts/chapter_editor_types.gd`, `scripts/get_suggested_chapter_unlock_price.gd`, `scripts/validate_comic_page_dimensions.gd`, `scripts/write_chapter_validation.gd`, `scripts/write_chapter_strings.gd`, `scripts/mobile/write_chapter_screen.gd`; store thêm `chapter_drafts` + `publish_chapter`; kiểm thử `tests/write_chapter_smoke.gd` (146 check) trong `tests/run_comic_smoke.gd`.

## Chỉnh sửa truyện — Mục 04 "Lựa chọn chương" (EditStoryScreen)

- Mở từ nút "Quản lý" trong thẻ tác phẩm; Mục 04 bỏ hẳn trường "Tiêu đề chương đầu" và bỏ dãy chip chương dễ tràn. Thay bằng thẻ **CHƯƠNG ĐANG SỬA** (số chương · tên chương · giá/N chương) kèm nút **Đổi chương**: bấm mở sheet "Chọn chương" dạng danh sách có ô tìm kiếm (số chương hoặc tiêu đề, bỏ dấu tiếng Việt), cuộn được và hiện hết chương dù truyện rất dài, đánh dấu "Đang sửa" ở chương hiện tại; chọn xong sheet tự đóng và nạp đúng chương. Đây là bộ chọn cùng kiểu với bộ chọn ngôn ngữ ứng dụng ở Hồ sơ.
- Đổi chương trong bộ chọn là nạp lại đúng tiêu đề, giá mở khóa `unlock_price_ink` và nội dung của chương đó: NOVEL đổ vào trình soạn chữ có đếm từ/ký tự, COMIC đổ lưới trang ảnh. Đang sửa dở mà đổi chương thì hộp `UI.confirm` hỏi trước, hủy thì giữ nguyên bản nháp.
- Giá mở khóa sửa tự do 0–100.000 INK (0 = miễn phí), hiện quy đổi tham chiếu `100 INK = 1 Pi`; không in INK thưởng, không đụng ví và không đặt cọc lại 1.000 INK.
- Nút **Lưu thay đổi** bị khóa kèm lỗi rõ ràng khi: tiêu đề trống/dưới 3 hoặc quá 120 ký tự; giá không phải số nguyên không âm; NOVEL dưới 80 ký tự; COMIC không có trang nào, quá 60 trang, sai JPG/PNG/WEBP hoặc sai chuẩn ảnh (rộng ≥ 800 px, cao ≥ 1000 px, tỷ lệ 0.40–1.60, ≤ 4 MB); hoặc truyện đã bị xóa sau tố cáo vi phạm thành công (cổng `StoryEditGateEngine`). Không kèm bài test, không audio.
- Lưu chỉ ghi đúng chương đang chọn qua `EDIT_TYPES.save` → `store.publish_chapter`; hồ sơ truyện được lưu trước, còn giá các chương khác được chụp lại rồi trả nguyên trạng sau bước đồng bộ giá của `update_story` nên không bị ghi đè hồi tố. Định dạng NOVEL/COMIC khóa theo truyện.
- Ngôn ngữ giao diện chỉ đọc `app_language` ở Hồ sơ (mặc định English), mục này không còn chip EN/VI; tách hẳn `nativeLanguage` của tài khoản và `originalLanguage` của truyện.
- Mã: `scripts/edit_story_chapter_types.gd`, `scripts/validate_chapter_update.gd`, `scripts/edit_story_chapter_strings.gd`, `scripts/mobile/edit_chapter_section.gd`, `scripts/mobile/chapter_picker_sheet.gd`, `scripts/mobile/m_edit_story.gd`; kiểm thử `tests/edit_story_smoke.gd` (199 check) và `tests/write_chapter_smoke.gd` (147 check).

## Đăng truyện mới — bước 04 cho truyện tranh

- Khi tác giả chọn định dạng Truyện tranh (COMIC), bước 04 đổi tiêu đề thành "Phát hành chương & giá mở khóa"; khung thông báo "Chuẩn kích thước ảnh của ứng dụng" giữ nguyên thiết kế, ba bước còn lại của form giữ nguyên.
- Ngay dưới khung chuẩn ảnh là ô "Tiêu đề chương đầu", dòng "Nội dung chương · tối thiểu 10 ảnh" và nút "Tải ảnh" mở hộp chọn nhiều tệp (PNG/JPG/JPEG/WEBP); ảnh đọc kích thước, dung lượng rồi kiểm bằng `COMIC_ENGINE.validate_image`, ảnh đạt mới được thêm vào chương, ảnh sai bị bỏ qua kèm thông báo. Mỗi ảnh đạt lưu cả `path` tệp gốc để trình đọc comic dựng ảnh thật.
- Chương đầu phải có tối thiểu 10 ảnh đạt chuẩn mới đăng được (`MIN_COMIC_IMAGES` trong `scripts/publish_story_engine.gd`); các nút ảnh mẫu, ảnh sai, sửa ảnh lỗi và khối giá mở khóa vẫn giữ để thử luồng.
- Mã: `scripts/mobile/publish_story_components.gd` (`comic_panel`), `scripts/mobile/m_publish_story.gd` (`pick_comic_images`, `_import_comic_files`), `scripts/publish_story_engine.gd`; kiểm thử `tests/publish_format_smoke.gd` (95 check).

## Dịch thuật trong Sáng tác

- Tab Dịch thuật chỉ có 2 nút vai trò; "Vai trò Tác giả" mở riêng `CreatorTranslationView` (không dàn nội dung bên dưới hai nút): header gồm nút quay lại tab, chip ngôn ngữ giao diện EN/VI, kicker `AUTHOR TRANSLATION` đỏ son, tiêu đề 27 serif và huy hiệu Tác giả, dòng `KINH TẾ KHÉP KÍN` + badge 100 INK = 1 Pi. Trong màn hình: thẻ PINE tối hiện INK khả dụng / INK đang bị khóa (quy đổi Pi) kèm nút đăng tin, bộ chọn bộ truyện của chính tài khoản (định dạng đã khóa NOVEL/COMIC, Tự sáng tác/Nguồn Web2, ngôn ngữ gốc, thể loại chuẩn, số bản dịch). Không có luồng ứng tuyển truyện người khác ở đây.
- Mỗi ngôn ngữ đích chỉ có đúng 1 dịch giả chính thức; thẻ bản dịch hiện dịch giả, tiến độ chương, doanh thu mở khóa giữ 90 ngày. Vụ tố cáo chất lượng chỉ vào mục Dịch thuật / Sáng tác sau kết luận ĐÚNG VI PHẠM của MODERATOR và bước dịch giả 72h; tác giả luôn thấy đủ 2 nút Nhắc nhở và Chấm dứt hợp đồng, kèm toàn bộ quá trình xử lý.
- Hàng chờ 30 ngày: mỗi ứng viên giữ nguyên 100% kết quả đánh giá trước đó (điểm, nhận xét sát nghĩa/xưng hô/sắc thái, bài test) và cọc 200 INK. Tác giả chọn trực tiếp từ hàng chờ; khi chốt, cọc 200 INK của người được chọn được chốt một lần (phân bổ công đánh giá theo tỷ lệ), không trừ ví tác giả, không in INK mới.
- Mốc 30 ngày áp cho cả ứng viên đang chờ tác giả chốt lẫn ứng viên đã vào hàng chờ: quá hạn thì tự rời hàng chờ và được hoàn đủ 200 INK vào số dư khả dụng, thẻ hiện "Còn N/30 ngày" và nút quét hạn của ngăn mô phỏng xử lý cả hai trạng thái. Hết hàng chờ: khóa nút chọn và bắt buộc mở form đăng tin tuyển mới kèm bài test theo định dạng đã khóa — NOVEL chọn đoạn/chương 200–500 từ; COMIC kiểm tra chuẩn kích thước ảnh, chọn đúng chương và đúng 10 ảnh (khác 10 bị chặn), cấm tác giả tự ứng tuyển truyện của mình.
- 3 tab đúng thứ tự **Tin của tôi (mặc định) → Ứng viên → Tố cáo**, segmented giống tab của Sáng tác (chip active đỏ son, chữ `#fff8f2`). "Tin của tôi" gộp doanh thu thực nhận INK/Pi + lượt mở khóa chương bản dịch, mỗi ngôn ngữ một thẻ có tỷ lệ chia Tác giả/Dịch giả/Nền tảng (tỷ lệ tác giả đặt ngay trong form đăng tin, chỉnh 10–80% bước 1% ở Tin của tôi khi chưa có dịch giả; bị khóa `language_taken` khi ngôn ngữ đã có dịch giả chính thức), nút Tạm đóng/Mở tuyển. "Ứng viên" tách Đã nhận và Danh sách chờ · 30 ngày (giữ nguyên danh sách khi đã có dịch giả, chỉ khóa nút duyệt). "Tố cáo" đồng bộ Việc cần xử lý ngay ở Tổng quan và nối thẳng `ReportCenterState`: mở chi tiết có đủ Nhắc nhở/Chấm dứt hợp đồng, ghi chú tùy chọn; lịch sử giữ lại sau khi quyết định.
- Mọi chữ chạy qua `scripts/creator_translation_types.gd` (`CT.t`): mặc định English, đọc `app_language` ở Hồ sơ (chip EN/VI đổi ngay), tách hẳn `nativeLanguage` và `originalLanguage` của truyện. Màu chỉ lấy token `UiKit` của Sáng tác (giấy PAPER/PAPER_2/SURFACE, mực INK/INK_2/MUTED, đỏ son ACCENT cho kicker/tab/CTA, vàng GOLD chỉ cho tiền/số/Pi, thẻ tối PINE, WARN_*/OK_* cho cảnh báo) — không mã màu rời rạc, không audio.
- Mã: `scripts/creator_translation_engine.gd` (hàm thuần), `scripts/waitlist30_days_logic.gd` (`can_select`, `group_row`, `accepted_row`), `scripts/creator_translation_types.gd` (token + chuỗi en/vi + định dạng 100 INK = 1 Pi), `scripts/author_translation_data.gd` (dữ liệu mẫu), `scripts/recruitment_flow_state.gd` (quét hạn + hoàn cọc), giao diện `scripts/mobile/creator_translation_view.gd`, `scripts/mobile/creator_translation_tab.gd`, `scripts/mobile/creator_translation_screen.gd` nối vào `scripts/mobile/m_studio.gd`; kiểm thử `tests/creator_translation_smoke.gd` (162 check).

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
- Tab Vai trò: thẻ Tác giả nêu rõ độc giả không bị khóa Sáng tác, huy hiệu tự bật khi đăng tác phẩm kèm ký quỹ 1.000 INK / 90 ngày, liệt kê truyện đã đăng (nguồn, ngôn ngữ gốc, dòng ký quỹ "hoàn dd/mm/yyyy") và nút Mở Sáng tác / Đăng truyện mới; thẻ Dịch giả nêu cọc 200 INK, tối đa 1 dịch giả/ngôn ngữ, hàng chờ 30 ngày hoàn đủ 200 INK, cấm tự dịch truyện của mình, liệt kê dự án dịch kèm tiến độ và nút Mở Trung tâm dịch thuật. Hai nút này luôn bấm được vì Sáng tác và Trung tâm dịch thuật không khóa theo vai.
- Mọi số liệu đọc từ tài khoản đang đăng nhập (đã lưu, đang đọc, tiến độ, stake, truyện sở hữu, job dịch); mở tủ, đọc tiếp, lưu/bỏ lưu hay chuyển tab không phát sinh INK.
- Mã: `scripts/library_engine.gd` (hàm thuần: chuẩn hóa tab, lọc/sắp xếp, đếm chương mới, tổng stake đang chạy, tổng hợp vai trò), `scripts/mobile/m_library.gd` (`MLibraryView`); kiểm thử `tests/library_smoke.gd` (51 check) trong bộ `tests/run_comic_smoke.gd`.

## Trung tâm tố cáo & phân xử

- Mở từ Ví → Kiếm INK → Trung tâm tố cáo, hoặc Hồ sơ → Chứng chỉ của tôi → Xem chi tiết → Thi ngay (Chứng chỉ kiểm duyệt). Bốn tab: Vụ việc, Ca của tôi, Cấp bậc, Sổ cái.
- Ba nhóm lỗi: Nội dung cấm, Đạo nhái, Vi phạm bản quyền. Người tố cáo cọc 20 INK (0,20 Pi). Mỗi tài khoản chỉ có **một lượt đang giữ cọc** trong cùng một vụ và cùng nhóm lỗi; sau khi vụ kết thúc và cọc 20 INK **thực sự được hoàn về ví**, tài khoản đó được tố cáo lại cùng tác phẩm, cùng nhóm lỗi bằng một vụ mới với cọc 20 INK mới. Còn chờ hoàn hoặc bị tịch thu cọc thì vẫn bị chặn. Người tố cáo trong vụ không được tự bỏ phiếu.
- Cổng Trung tâm theo ngôn ngữ: một ngôn ngữ chỉ có Trung tâm tố cáo hoạt động khi kiểm kê chứng chỉ kiểm duyệt **đơn ngữ** ACTIVE đạt ≥ 20 người (chứng chỉ cặp en-vi, zh-ja… chỉ thuộc Trung tâm dịch giả, không được đếm). Chưa đủ 20: đơn tố cáo ghi nhận "Treo đơn · chờ mở Trung tâm", **chưa thu cọc 20 INK**, truyện vẫn hiển thị; đạt ngưỡng thì tự kích hoạt (kèm sweep), lúc đó mới khóa cọc và những người thiếu dư có 14 ngày nạp đủ.
- Cửa sổ gom tính từ lượt tố cáo hợp lệ đầu tiên và kéo dài 30 ngày. Số người tố cáo một tác phẩm là không giới hạn: đủ 5 độc giả khác nhau (mỗi tài khoản một lượt trong cùng vụ) là vụ việc mở **hội đồng mù Cấp 1**; người thứ 6, thứ 7… vẫn gửi được, được ghép vào chính vụ đang xét và khóa 20 INK như những người trước. Chưa đủ 5 thì giữ trạng thái "Đang gom tố cáo (X/5 độc giả)" và khóa 20 INK mỗi người. Quá 30 ngày vẫn chưa đủ 5 độc giả thì đóng cửa sổ và hoàn 100% cọc 20 INK cho từng người.
- Hội đồng mù thay thế phễu tự nhận 48h: số suất = floor(40%·|C1|) + floor(30%·|C2|) + floor(10%·|C3|), nếu không còn C2 lẫn C3 thì floor(60%·|C1|); luôn floor, không đảm bảo tối thiểu. Cấp ngồi ghế lấy theo bậc kiểm duyệt của tab "Cấp bậc" (cơ chế lên/hạ cấp: số ca · độ chính xác · đúng hạn), chứng chỉ đơn ngữ chỉ quyết định tư cách được đếm theo ngôn ngữ. Suất đẩy thẳng vào "Ca của tôi" với SLA 24h; quá hạn thì suất chuyển người khác (tối đa 3 lần/vụ) và **treo "Ca của tôi"** của người bỏ lỡ 7 ngày/lần, tích lũy tối đa 30 ngày — không trừ uy tín, không tịch thu stake. Tác giả, người tố cáo và dịch giả liên quan bị loại khỏi hội đồng; danh tính ẩn cả hai chiều.
- Đạt >= 90% đồng thuận vi phạm (có trọng số) là kết quả sơ bộ được chấp thuận; hệ thống gửi toàn bộ hồ sơ, nhóm lỗi, bằng chứng và tỷ lệ đồng thuận cho tác giả, chưa chia INK ở bước này.
- Tác giả khiếu nại bằng cọc 100 INK kèm lý do và bằng chứng phản biện. Nếu chưa có Cấp 2, hồ sơ gửi ngẫu nhiên cho 50% kiểm duyệt viên Cấp 1 hợp lệ; nếu đã có Cấp 2 và Cấp 3 thì chuyển lên Cấp 2 & Cấp 3 xét lại.
- Chỉ độc giả thuần túy (không huy hiệu Tác giả/Dịch giả) được kiểm duyệt và xét lên/hạ cấp. Người có huy hiệu bị khóa ca kèm lý do; nếu nhận huy hiệu giữa chừng thì chuyển LOCKED_CONFLICT_OF_INTEREST, ngừng nhận ca mới nhưng được hoàn tất ca đang mở.
- Danh tính kiểm duyệt viên luôn ẩn: lưu trình chỉ hiện mã theo tầng/phiên (C1-A7F, C2-M3K, C3-X9P) kèm cấp bậc và trọng số 1,0x / 1,25x / 1,5x. Hệ thống nội bộ ánh xạ mã về tài khoản thật để tính độ chính xác và trả INK.
- Ba cấp bậc kiểm duyệt: Cấp 1 Tập sự (1,0x), Cấp 2 Tin cậy (1,25x), Cấp 3 Tinh hoa (1,5x). Lên Cấp 2 cần >= 15 ca, độ chính xác >= 80% (cả 15 ca gần nhất), đúng hạn >= 90%, không vi phạm 14 ngày. Lên Cấp 3 cần >= 35 ca (tối thiểu 15 ca ở Cấp 2), độ chính xác >= 88% (15 ca gần nhất >= 86%), đúng hạn >= 95%, không bị hạ cấp 30 ngày.
- Hạ cấp sau tối thiểu 10 ca ở cấp hiện tại: Cấp 3 → Cấp 2 khi 15 ca gần nhất < 82% hoặc tổng thể < 84%; Cấp 2 → Cấp 1 khi 15 ca gần nhất < 75% hoặc tổng thể < 76%. Bỏ lỡ 2 ca liên tiếp thì tự tắt nhận ca 24 giờ (AUTO_PAUSED_24H).
- Cọc tác phẩm 1.000 INK (10 Pi) giữ theo chu kỳ 90 ngày, hoàn đủ nếu không có vi phạm đúng.
- Vi phạm: quỹ phạt gồm ký quỹ 1.000 INK (+ 100 INK cọc khiếu nại nếu có) cộng toàn bộ cọc tố cáo sai (20 INK/người) và cọc kiểm duyệt phiếu sai (5 INK/phiếu), thu trước khi chi. Chia 20% cho người tố cáo đúng (chia đều, kèm hoàn 20 INK cọc gốc mỗi người) và 80% cho phiếu kiểm duyệt đúng theo trọng số cấp (1,00x / 1,25x / 1,50x); chỉ phiếu đúng được chia, phiếu sai mất cọc. Công thức: quỹ × 20% / số người đúng và quỹ × 80% × W_i / ΣW, tính bằng cent, phần lẻ làm tròn xuống ở lại quỹ xử lý (mã RCN).
- Không vi phạm (khiếu nại thắng): cọc tác phẩm giữ tiếp 90 ngày, hoàn 100 INK cọc khiếu nại; 100% cọc tố cáo (20 INK × mọi người) cộng cọc phiếu kiểm duyệt sai nhập quỹ, chia hết cho phiếu đúng theo trọng số cấp.
- Phần lẻ làm tròn chuyển quỹ xử lý hệ thống; tuyệt đối không in thêm INK, mọi khoản chia chỉ lấy từ cọc đã khóa. Hiển thị quy đổi 100 INK = 1 Pi ở mọi bảng kê.
- Bảng mô phỏng cho phép thêm từng độc giả tố cáo, đủ 5 độc giả mở hội đồng mù, tua quá 30 ngày để hoàn cọc, tua quá 24 giờ/suất để thấy giao lại và treo Ca của tôi, ép hội đồng đạt ngưỡng chốt, gửi khiếu nại 100 INK, chạy xét lại 50% Cấp 1 hoặc Cấp 2 & 3, và chốt vi phạm để xem ngay bảng chia 1.100 INK. Dữ liệu lưu tại user://report_center.json; hồ sơ cấp bậc tại user://moderator_rank.json.

## Hồ sơ (MProfileView)

- Hồ sơ mở đầu bằng thẻ PINE (đã bỏ tiêu đề "Định danh & huy hiệu" và dòng "Tài khoản Pi…"): avatar, tên hiển thị, bút danh (chỉ khi có), dòng "Giới thiệu ngắn" (`profile_bio`) nằm ngay dưới tên trong cùng cột chữ với tên (không tràn sang trái dưới avatar), dải 3 số liệu với cùng một vạch phân cách 1px có đệm hai bên giữa mọi cặp (Tác giả đang theo dõi | Đang đọc | Chuỗi đọc) và nút Chỉnh sửa hồ sơ. Huy hiệu Tác giả/Dịch giả đã đạt hiển thị ngay sau tên (`_earned_badges`); đã bỏ hẳn bảng "Trạng thái huy hiệu", dòng "Thành viên từ 2023", chip vai "NGƯỜI ĐỌC", huy hiệu KYC và khối PI/INKBAY ID (`pi_user_…`).
- Mục "Chứng chỉ của tôi" (bỏ số thứ tự và dòng phụ): thẻ số chứng chỉ hiệu lực + nút "Xem chi tiết" (mở `CertificateDetailsSheet`); đã bỏ nút "Mở phòng thi chứng chỉ". Sheet chi tiết liệt kê đủ 4 danh mục — Chứng chỉ ngôn ngữ bản địa / kiểm duyệt / đánh giá / dịch giả — mỗi danh mục có trạng thái thật và 2 nút **Chi tiết** (mở trang điều kiện/trạng thái theo từng ngôn ngữ, có nút quay lại danh sách) và **Thi ngay**. "Thi ngay" của ngôn ngữ bản địa mở `WorldLanguagePickerSheet` chế độ `exam` (cùng kiểu bộ chọn ngôn ngữ ứng dụng), mỗi ngôn ngữ có nút **Mở phòng thi** mở `LanguageExamScreen` đúng ngôn ngữ; ngôn ngữ chưa có bộ đề, đang `PENDING_REVIEW` hoặc còn hạn chờ 72 giờ thì hiện thông báo "Hiện tại nền tảng vẫn chưa hỗ trợ, vui lòng chờ phiên bản sau." (kèm lý do chờ) và không mở phòng thi. Ba danh mục còn lại đều đi qua cửa ngôn ngữ bản địa: nếu ngôn ngữ hồ sơ chưa ACTIVE, bấm **Thi ngay** mở sheet Cần chứng chỉ ngôn ngữ bản địa (nhãn cert_need_language_*) kèm nút **Thi ngay** mở đúng bộ chọn ngôn ngữ thi như danh mục 01; khi đã ACTIVE thì mở thẳng màn Kiểm duyệt viên, Trung tâm đánh giá bản dịch, và Chứng chỉ Dịch giả (chỉ vào bài của cặp đã mở đề, ngược lại mở danh sách cặp). Chứng chỉ Kiểm duyệt và Đánh giá đã hiệu lực chỉ còn nút **Chi tiết**; Chứng chỉ Dịch giả vẫn giữ **Thi ngay** để vào màn chứng chỉ dịch giả. Đã bỏ khỏi hồ sơ các khối Tiếng Việt–thi ngay, Xác thực ngôn ngữ bản địa, Kiểm duyệt viên & uy tín, Thẩm định ngôn ngữ bản địa; lối vào các màn đó nằm trong sheet chi tiết và phòng thi.
- Khối "Giới thiệu về nền tảng" nằm ngay dưới "Chứng chỉ của tôi" và trên "Cài đặt": thẻ SURFACE riêng chứa dòng mô tả ngắn + nút đỏ "Sách trắng INKBAY" (`WhitepaperButton`) mở `WhitepaperSheet`. Nút đã tách hẳn khỏi thẻ Ngôn ngữ ứng dụng (không còn nút/vạch phân cách trong thẻ đó). Nội dung lấy từ `docs/whitepaper/<mã ngôn ngữ>.md` theo `AppLanguage.code()`: `en.md` là bản gốc có hiệu lực, `vi.md`… bản dịch đầy đủ; ngôn ngữ chưa có tệp thì hiện bản tiếng Anh kèm ghi chú "Chưa có bản dịch…".
- Khối "Cài đặt" (đổi từ "Cài đặt ứng dụng, đọc truyện & thông báo", bỏ số 03): Ngôn ngữ ứng dụng chỉ còn nút đỏ "Chọn ngôn ngữ" mở bộ chọn toàn cầu (English/Vietnamese nằm chung danh sách như mọi ngôn ngữ), Cài đặt đọc NOVEL/COMIC, Thông báo. Bộ chọn hiển thị trọn 98 ngôn ngữ khi duyệt (bỏ mức cắt 60 dòng từng làm Tiếng Việt không xuất hiện), gõ mã VI / vie / vi-VN tự nhận ra Tiếng Việt và đưa lên đầu kết quả. Đã bỏ khối "Tài khoản & Dữ liệu" cùng các sheet giới thiệu bạn đọc, quyền riêng tư, điều khoản, trợ giúp, đăng xuất, đặt lại dữ liệu mẫu.
- Mã: `scripts/mobile/m_profile.gd`; ngăn Mô phỏng của hồ sơ còn hai nhóm Vai trò tài khoản và Mở nhanh mô phỏng.

## Ví Pi & INK

- Ví tách bạch bốn nhóm dòng tiền: số dư khả dụng (kèm Tip cộng ngay), doanh thu mở khóa bản dịch khóa 90 ngày, cọc tác phẩm 1.000 INK / 90 ngày và cọc tố cáo 20 INK / 30 ngày, cọc khiếu nại 100 INK, cùng Stake INK hoàn 100% gốc. Mọi thẻ đều hiện quy đổi 100 INK = 1 Pi.
- Header Ví chỉ còn tiêu đề `Ví của tôi` (bỏ eyebrow "INKBAY · TÀI SẢN CỦA BẠN", badge "INK · Mô phỏng" và dòng phụ "Số dư, doanh thu và các khoản ký quỹ bằng INK."). Thẻ Tổng tài sản không còn nhãn "● Đồng bộ"; tiêu đề "Kiếm INK" không còn badge "100 INK = 1 Pi" (tỷ giá vẫn nêu trong chi tiết từng vai trò và sheet nạp/rút).
- Nội dung Ví luôn rộng đúng 390px khung máy: tiêu đề thẻ vai trò dùng `HFlowContainer` để badge trạng thái tự xuống dòng thay vì đẩy trang rộng quá khung (trước đây thẻ "Trở thành Đánh giá viên" làm ScrollContainer rộng 408px, lệch phải).
- Thẻ Tổng tài sản chia đúng 3 phần: `TỔNG TÀI SẢN` (tổng = khả dụng + bị khóa, nút `Ẩn số dư` / `Hiện số dư` đổi `app.wallet_balance_hidden`, che cả INK lẫn Pi bằng `••••`), `SỐ DƯ KHẢ DỤNG` (dòng "≈ X Pi · rút được ngay", 2 nút `Nạp INK` và `Rút Pi về ví của tôi`) và `SỐ DƯ BỊ KHÓA · KHÔNG THỂ RÚT` (tổng INK khóa, ≈ Pi, nút `Xem chi tiết`). Không còn bảng liệt kê khoản khóa ngay trong thẻ.
- Sheet `Chi tiết số dư bị khóa` (`WalletFundingComponents.open_locked_details`) đọc `WalletVaultState.locked_details()`: mỗi khoản có tên + pill mã khoản, lý do/nguồn phát sinh, INK + Pi (100 INK = 1 Pi), ngày tạo, ngày mở khóa kèm số ngày còn lại, điều kiện mở khóa và danh sách truyện liên quan; footer cộng đúng `locked_total_exact()` nên tổng luôn khớp Số dư bị khóa trên thẻ. Ký quỹ tác phẩm (`story`) chỉ nêu thời gian dự kiến mở khóa (không nêu điều kiện) vì vi phạm là mất 1.000 INK. Không có khoản nào tự sinh INK.
- Tổng tài sản chỉ còn hai nút hành động `Nạp INK` và `Rút Pi về ví của tôi`; bảng ngay dưới tách bạch INK khả dụng với INK đang bị khóa (ký quỹ 90 ngày, doanh thu bản dịch, cọc ứng tuyển dịch giả, cọc tố cáo/khiếu nại, stake) và nêu rõ khoản khóa không thể rút. Các lối Tip, Stake, Khoản cọc, Sổ cái, Quy đổi INK không còn nằm trong cụm nút này.
- Rút Pi: tối thiểu 10 INK và tối đa bằng INK khả dụng; 100 INK = 1 Pi, phí rút cố định 0,01 Pi, thực nhận = Pi quy đổi - 0,01 Pi. Xác nhận chỉ trừ INK khả dụng, không in thêm INK, không đụng khoản khóa; yêu cầu ghi ngay vào Lịch sử Nạp & Rút ở trạng thái Đang chờ xử lý (mô phỏng, chưa gửi on-chain).
- Lịch sử Nạp & Rút nằm ngay dưới Tổng tài sản với bộ lọc `Tất cả` / `Nạp INK` / `Rút Pi`; mở từng giao dịch để xem INK đã nạp/rút, Pi quy đổi, phí 0,01 Pi, Pi thực nhận, thời gian, mã giao dịch và trạng thái Hoàn thành / Đang chờ xử lý / Thất bại / Hoàn lại.
- Doanh thu bản dịch chỉ chuyển sang khả dụng khi hết 90 ngày sạch vi phạm. Nếu bản dịch bị kết luận VI PHẠM, áp dụng Phương án A: hủy chuyển sang khả dụng và hoàn đúng phần INK độc giả đã trả để mở khóa (chia theo tỉ lệ tiền mỗi người đã trả, phần lẻ dồn về người đầu tiên), ghi từng dòng hoàn vào sổ cái; không in thêm INK.
- Cọc tố cáo: số người tố cáo không giới hạn; đủ 5 độc giả khác nhau trong 30 ngày là vụ mở hội đồng mù Cấp 1, người thứ 6 trở đi vẫn tố cáo được vào cùng vụ; ngôn ngữ chưa đủ 20 kiểm duyệt viên ACTIVE thì đơn treo, chưa thu cọc. Quá 30 ngày chưa đủ thì đóng cửa sổ và hoàn 100% cọc 20 INK cho từng người, sau đó mỗi người có thể tố cáo lại bằng vụ mới. Mỗi tài khoản chỉ có một lượt đang giữ cọc trong cùng vụ/nhóm lỗi cho tới khi cọc được hoàn. Tác giả chỉ thấy thông báo tác phẩm bị tố cáo sau khi kiểm duyệt viên đã xác nhận vi phạm; vụ còn gom 30 ngày, hồ sơ đang trong hội đồng mù 24h/suất hoặc vụ quá hạn/đã hoàn cọc không hiện badge "đang bị tố cáo".
- Cọc khiếu nại 100 INK: thắng kiện hoàn đủ 100 INK và giữ nguyên ký quỹ 90 ngày; thua kiện thì tịch thu quỹ tối thiểu 1.100 INK (cộng cọc bên sai trước khi chia).
- Chia quỹ khi vi phạm: 20% (≥ 200 INK, hoặc ≥ 220 khi có khiếu nại) chia đều người tố cáo đúng kèm hoàn 20 INK cọc gốc mỗi người; 80% (≥ 800 INK, hoặc ≥ 880 khi có khiếu nại) chia kiểm duyệt viên chấm đúng theo trọng số 1,0x / 1,25x / 1,5x kèm hoàn 100% cọc kiểm duyệt; cọc tố cáo sai và cọc phiếu sai nhập quỹ trước khi chia. Chia bằng đơn vị cent; phần lẻ làm tròn xuống ở lại quỹ xử lý đối soát.
- Stake INK chỉ cho tác phẩm của người khác (tự stake bị chặn), hoàn đúng 100% gốc khi hết kỳ hoặc rút hợp lệ, không lãi.
- Người có huy hiệu Tác giả hoặc Dịch giả bị khóa quyền kiểm duyệt; ví hiển thị băng cảnh báo xung đột lợi ích nhưng vẫn quản lý dòng tiền bình thường.
- Sổ cái lọc theo Khả dụng & Tip / Khóa 90 ngày / Cọc & Khiếu nại / Chia thưởng 20%-80% / Stake INK, mỗi dòng ghi INK, Pi và mã ẩn danh kiểm duyệt viên khi liên quan phân xử.
- Ví khởi động sạch tại user://wallet_vault.json (khung `production_clean_v*` đánh dấu di dời); không còn số dư mẫu hay nút "Đặt lại kịch bản ví mẫu".

## Đánh giá ngôn ngữ bản địa

- Màn hình `NativeLanguageAssessmentScreen` (lối "Mở phòng thi chứng chỉ" ở Hồ sơ đã bỏ) gồm thẻ hồ sơ thẩm định, bài thi động, phiếu phân tích kết quả, vòng xoay ngân hàng đề và bảng mô phỏng.
- Bài thi 10 câu / 15 phút, ba phần trọng số 40% sắc thái – 35% so sánh bản dịch – 25% vi phạm & tự luận dịch 80–120 từ, kèm 3 câu bắt buộc (bẫy dịch máy, bẫy thiếu bằng chứng, nguyên tắc khách quan).
- Chống trùng lặp: engine ưu tiên câu ít phơi sáng, loại biến thể đã gặp (`seenQuestionIds`), xáo phương án bằng seed riêng và gắn cờ câu có tỷ lệ đúng bất thường.
- Phán quyết lai hai tầng: tự động chấm; >= 80% và đúng 100% cổng bắt buộc là ĐẠT; dưới 75% hoặc trượt cổng là CHƯA ĐẠT; 75–79% đủ cổng thì ẩn danh chuyển hội đồng Bậc 2/Bậc 3 (3 phiếu LA-XXX, cần 2/3 đồng thuận). Nộp dưới 90 giây bị gắn cờ quá nhanh.
- Cooldown thi lại 24 giờ sau lần trượt đầu, 72 giờ từ lần thứ hai; bỏ hạn 2 ca liên tiếp tự khóa nhận ca 24 giờ.
- Bậc thẩm định: Bậc 1 khi vượt bài; Bậc 2 cần 25 ca, 88% đồng thuận; Bậc 3 Cấp cao cần 50 ca (25 ca ở Bậc 2), 93%, bài nâng cao. Hạ cấp khi độ chính xác dưới 84% (Bậc 2) hoặc 90% (Bậc 3).
- Chỉ độc giả thuần túy (không huy hiệu Tác giả/Dịch giả) được thẩm định chéo và lên Bậc 2/Bậc 3; hồ sơ mang huy hiệu vẫn làm bài được nhưng bị khóa quyền thẩm định chéo.
- Không phát INK thưởng cho việc đạt bài hay thăng bậc; bậc chỉ mở quyền và trọng số trong các quỹ phân xử có sẵn (100 INK = 1 Pi).
- Hồ sơ ngôn ngữ khởi động sạch tại user://language_assessment.json; ngân hàng đề và luồng thi giữ nguyên, không còn dữ liệu mẫu hay nút "Đặt lại hồ sơ ngôn ngữ mẫu".

## Hệ thống thiết kế & ngăn Mô phỏng

- Design tokens ở `scripts/ui_tokens.gd` (`UITokens`: màu semantic, khoảng thở, bán kính, cỡ chữ) và component dùng chung ở `scripts/ui_components.gd` (`UI`: card, section, status_pill, countdown, currency quy đổi INK↔Pi, stat, empty_state, notice, rule_note, segmented, tone_button, confirm). `UiKit` giữ bảng màu giấy/mực/son gốc cho control nền.
- Không lặp lại thẻ, nút, pill giống nhau trong từng màn hình: mọi màn hình dùng `UI` + `UITokens`; trạng thái rỗng/khóa/cảnh báo lấy từ cùng một bộ màu semantic.
- Quy tắc dài chỉ nằm ở `scripts/ui_rules.gd` (`UIRules.economy/moderation/assessment`), mở bằng `app.open_rules_sheet(topic)`. Mỗi màn hình chỉ hiện một dòng quy tắc gắn trực tiếp hành động đang làm.
- Toàn bộ nút giả lập thời gian/sự kiện gom vào `SimDrawer` (`scripts/mobile/sim_drawer.gd`): nút nổi nhỏ "◎ N" mở ngăn "Mô phỏng & kiểm thử"; màn hình đăng ký bằng `app.set_sim_groups(self, groups)`. Ngăn có nhóm "Vai thử nghiệm" để đổi tài khoản và kiểm tra khóa xung đột lợi ích Tác giả/Dịch giả.
- Ví Pi & INK là nơi duy nhất liệt kê chi tiết số dư, cọc, khóa 90 ngày, chia 20%/80% và sổ cái; các màn hình khác chỉ hiện số dư tóm tắt kèm nút mở Ví.

## Thi chứng chỉ theo ngôn ngữ (Language Exam)

- Màn `LanguageExamScreen` (Godot: `scripts/mobile/m_language_exam.gd`) mở từ Hồ sơ → Chứng chỉ của tôi → Xem chi tiết → "Thi ngay", hoặc từ thẻ chứng chỉ trong Hồ sơ. Đề 100% văn bản, không có phần nghe.
- Ba lớp ngôn ngữ tách bạch: `appLanguage` (giao diện, đổi ở Hồ sơ, fallback `en` khi chưa có bản dịch đầy đủ), ngôn ngữ thi (`targetExamLanguage`), và `originalLanguage` của truyện.
- Bốn nhóm năng lực: MT_DETECTION 25%, TONE_CONTEXT 30%, READING_INFERENCE 25%, IDIOM_GENRE 20%; đạt khi tổng >= 85% và mỗi nhóm >= 70% (không bù trừ chéo).
- Trạng thái theo từng ngôn ngữ: NOT_STARTED -> PENDING_REVIEW (khóa thi lại) -> ACTIVE (mở chứng chỉ dịch giả đúng ngôn ngữ đó). Thi trượt chờ 72 giờ.
- Tín hiệu tin cậy ghi kèm lượt thi: thời gian làm bài thực tế, số lần rời màn hình, cờ nộp do hết giờ.
- Ngân hàng đề có sẵn cho `en`, `vi`, `ja`; ngôn ngữ khác trong danh mục toàn cầu báo "chưa có ngân hàng đề" thay vì mở đề rỗng.
- Thẻ QA trong màn hình đổi nhanh trạng thái / ngôn ngữ giao diện / đặt lại dữ liệu mẫu để kiểm thử.
- Không phát INK thưởng cho việc làm bài hay đạt chứng chỉ; kinh tế giữ 100 INK = 1 Pi.
- Kiểm thử: `tests/language_exam_smoke.gd` (109 checks) chạy trong `tests/run_comic_smoke.gd`.

## Điều hướng và nút Quay lại

- Mỗi màn hình gọi `app._enter_screen(key, rebuild_callable, is_tab)` trong `scripts/app.gd`; `rebuild_callable` dựng lại đúng màn hình đó kèm tham số (slug, chương, ngôn ngữ, id dự án).
- `app.go_back()` lấy màn hình trước trong `nav_history` và dựng lại chính nó, không nhảy về tab. Bấm tab (thanh dưới) thì `nav_history` được xoá; màn chi tiết thì được đẩy vào lịch sử.
- Nếu màn hình đích đã có trong lịch sử (ví dụ Reader → Chi tiết truyện), lịch sử được cắt tới đó để không sinh vòng lặp Quay lại qua lại giữa hai màn.
- Lịch sử rỗng (màn chi tiết mở trực tiếp) thì Quay lại rơi về tab đang đứng (`back_to_tab`).
- Mọi nút "‹ Quay lại" ở màn chi tiết gọi `app.go_back()`; các nút có nhãn đích rõ ràng ("‹ Tác phẩm", "‹ Studio", "‹ Dịch thuật") vẫn đi thẳng tới đích đó.

## Ngôn ngữ giao diện toàn cục

- `scripts/app_language.gd` giữ trạng thái `appLanguage` tĩnh cho cả ứng dụng: `AppLanguage.code()`, `t(vi_text)` dịch nhãn, `tf(template, args)` dịch câu mẫu có `%s/%d` rồi mới ghép số, `tier()` trả `STANDARD` (12 ngôn ngữ ghim đầu) hoặc `AI_TRANSLATED`, và `add_listener/remove_listener` làm ngữ cảnh ngôn ngữ.
- `scripts/app.gd` nạp ngôn ngữ từ `store.settings["app_language"]` trước khi dựng khung, đăng ký `_on_app_language_changed`: đổi ngôn ngữ là cập nhật nhãn thanh điều hướng và dựng lại đúng màn hình đang mở (`_nav_rebuild`). Không màn nào tự giữ state ngôn ngữ riêng.
- `UiKit.label/button/ghost_button/cream_button/white_button/ghost_light/chip/badge/tracked/wrap` và lớp `UI` đều đi qua `AppLanguage.t`, nên thẻ, nút, badge, rule note của mọi màn hình đổi theo cùng một nguồn. Chuỗi dữ liệu (tên truyện, nội dung chương, tên người) không bị dịch.
- Bộ chọn ở Hồ sơ (`scripts/mobile/ui_language_sheet.gd`): 12 ngôn ngữ phổ biến ghim đầu đổi ngay; kho ngôn ngữ thế giới có ô tìm theo mã ISO/tên, mỗi dòng gắn nhãn "Bản dịch AI".
- Ngôn ngữ ít phổ biến mở `scripts/mobile/ai_translation_warning_sheet.gd` (nền navy đậm, chặn nền) với đúng 2 lựa chọn: "Dùng bản dịch AI" và "Chuyển sang tiếng Anh (en)"; bấm nền để giữ nguyên ngôn ngữ hiện tại.
- `scripts/ai_ui_translator.gd` tra glossary sinh sẵn của đúng mã ngôn ngữ → cache `code:schemaVersion` → từ điển `en` → chuỗi gốc; không bao giờ trả chuỗi rỗng. Cache lưu trong `store.settings["ui_translation_cache"]`. Glossary phải đứng trước cache: cache cũ trên máy người dùng từng đè mất bản dịch vừa sinh lại.
- Toàn bộ giao diện phủ tiếng Anh trước (`scripts/app_language.gd`, `scripts/i18n/en_*.gd`), rồi dịch từ chính bản tiếng Anh đó sang 12 ngôn ngữ ưu tiên, rồi sang các ngôn ngữ khác. Gói bản dịch sinh lúc phát triển, game không gọi mạng: `tests/dump_keys_tmp.gd` xuất `tests/_en_map.tsv` (2.869 khóa), `tools/i18n_pipeline.ps1` dịch theo lô, `tools/build_glossaries.ps1` sinh `scripts/i18n/glossary_<mã>.gd`.
- Glossary đã sinh: 10 ngôn ngữ ưu tiên còn lại (zh, es, hi, ar, fr, pt, ru, ja, ko, id) và 18 ngôn ngữ bổ sung (nl, pl, tr, uk, sv, cs, ro, hu, el, he, fa, ur, ms, th, bn, ta, km, sw). Thêm ngôn ngữ mới chỉ cần chạy `powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_glossaries.ps1 -Codes <mã>`; `UiLanguageGlossaries.entry()` tự nhận file mới, không phải sửa mã.
- Nhãn điều hướng và tiêu đề bốn trung tâm viết tay trong `NAV_OVERRIDES` (`scripts/ui_language_glossaries.gd`) vì máy dịch hay chọn sai nghĩa ("Sáng tác" thành 工作室/사진관, "Cấp bậc" thành Étage/층).
- Font dự phòng theo hệ chữ: `scripts/ui_kit.gd` nạp msyh/malgun/Nirmala/YuGoth/Leelawadee/Tahoma nên Hán, Hangul, Devanagari, Ả Rập, Thái, Do Thái, Hy Lạp, Kirin đều vẽ được. Chưa có font Amharic (am) và Myanmar (my) trên máy này.
- Chưa làm RTL: tiếng Ả Rập, Do Thái, Ba Tư, Urdu vẽ đúng chữ nhưng bố cục vẫn trái sang phải.
- Ba lớp ngôn ngữ tách bạch: `appLanguage` (giao diện), ngôn ngữ chứng chỉ/bản địa (`language_exam`, `language_assessment`), và ngôn ngữ gốc/đích của từng truyện. Đổi giao diện không ghi đè hai lớp còn lại và không đổi bất kỳ số dư INK/Pi nào.

## Lớp giải thích dùng chung (trợ giúp tại chỗ)
- Bề mặt chính chỉ giữ số liệu, trạng thái và nút thao tác; phần dài nằm sau một nút nhỏ "Cách hoạt động". Không biến màn hình thành trang văn bản.
- `scripts/help_content.gd` (`HelpContent.topic(key)`) giữ nội dung đúng 3 phần cho 10 chủ đề: `wallet`, `locked`, `invite`, `hiring`, `assessment`, `report`, `stake`, `language`, `certificate`, `chapter` (mặc định là `wallet`). Mỗi chủ đề trả `{title, role, steps[], rules[]}`.
- `scripts/mobile/explain_components.gd` (`ExplainComponents`) là helper tái sử dụng: `info_button(app, topic, dark)` trả nút "Cách hoạt động" (chip trên nền sáng, ghost trên nền PINE), `open(app, topic)` mở bottom sheet 660px với 3 khối "VAI TRÒ & TÁC DỤNG", "CÁC BƯỚC CẦN LÀM", "QUY TẮC SỔ CÁI & LƯU Ý" và nút "Đã hiểu"; `sections_into()` chèn 3 khối đó vào một sheet có sẵn.
- Bản tiếng Anh của toàn bộ chuỗi giải thích nằm ở `scripts/i18n/en_help.gd` (đã đăng ký trong `scripts/app_language_extra.gd`), nên chuỗi đi tiếp pipeline glossary sang 12 ngôn ngữ ưu tiên và các ngôn ngữ khác; `UiKit` tự gọi `AppLanguage.t` nên không truyền chuỗi đã dịch hai lần.
- Vị trí đã gắn nút: thẻ Tổng tài sản ở Ví (`wallet`), cạnh "Xem chi tiết" của Số dư bị khóa và trong sheet chi tiết khoản khóa (`locked`), thẻ Mã mời ở Hồ sơ và thẻ Mã mời ở Ví → Kiếm INK (`invite`), đầu Trung tâm dịch thuật + đầu Dịch thuật sáng tác (`hiring`), tiêu đề Trung tâm Đánh giá (`assessment`), tiêu đề Trung tâm tố cáo (`report`), tiêu đề Đẩy hạng truyện và sheet Stake ở chi tiết truyện (`stake`), thẻ Ngôn ngữ ứng dụng ở Hồ sơ + sheet chọn ngôn ngữ (`language`), thẻ Chứng chỉ ở Hồ sơ + sheet Chứng chỉ của tôi (`certificate`), Mục 04 Lựa chọn chương khi chỉnh sửa truyện (`chapter`).
- Quy tắc nội dung trong mọi chủ đề: kinh tế khép kín 100 INK = 1 Pi, làm tròn xuống, không in INK ảo; chỉ NOVEL / COMIC, không audio; giữ nguyên thiết kế gốc (navy/PINE + trắng/CREAM + vàng ánh kim).

## Mã mời cá nhân 6 ký tự
- Mỗi tài khoản có đúng một mã 6 ký tự, luôn đủ chữ hoa A-Z, chữ thường a-z và chữ số 0-9; 3 ký tự còn lại lấy từ bảng 62 ký tự rồi xáo trộn Fisher-Yates bằng hạt giống `Crypto`. Mã phân biệt hoa/thường: `Kx7Qm2` khác `kx7qm2`.
- Không bao giờ in INK khi cấp mã hay khi liên kết. Hoa hồng vẫn là 1% giá mở khóa chương trả phí, trích từ 10% phí nền tảng (90% tác giả/dịch giả + 1% người mời + 9% nền tảng), rà soát và thu hồi trong 90 ngày.
- Chống trùng: `InviteCode.generate_unique()` sinh lại tối đa 128 lần (thêm 4.096 mẫu dự phòng) và chỉ ghi vào `code_index` khi mã chưa có chủ; `_repair_index()` dọn ánh xạ trùng khi nạp tệp `user://invite_codes.json`. Mã demo cũ dạng `INK-XXXXXX` chỉ còn là bí danh tra cứu, tài khoản được cấp mã 6 ký tự mới.
- Liên kết một lần tại Hồ sơ: sau khi liên kết, ô nhập bị ẩn, chỉ còn mã đã liên kết và mã cá nhân của chính tài khoản (kèm Sao chép). Chặn tự mời, chặn vòng lặp A↔B, chặn mã sai định dạng.
- Mã nguồn: `scripts/invite_code.gd`, `scripts/invite_state.gd`, `scripts/mobile/invite_components.gd`, chuỗi tiếng Anh `scripts/i18n/en_invite.gd`; kiểm thử `tests/invite_code_smoke.gd` (39 checks, gồm 3.000 mã ngẫu nhiên, 800 tài khoản, case-sensitive, ẩn ô nhập sau liên kết).

## Khởi động sạch dữ liệu mô phỏng cũ (2026-12-03)
- Theo yêu cầu người dùng: xóa toàn bộ dữ liệu demo cũ — Hạ Vũ/Trần Mộc/Linh San/Đỗ Nam, 8 truyện seed, Kẻ Săn Ký Ức, ví mẫu, hồ sơ thi mẫu — cả trong `res://content` lẫn `user://`. App mở ra rỗng thật sự; mọi nội dung hiển thị đến từ luồng Đăng truyện của người dùng hoặc tài khoản SIM.
- Giữ nguyên cơ chế + giao diện phần SIM: `SimulationLabState` (35 tài khoản), đổi vai trò trong app thật, ngân hàng đề thi, `image_spec` truyện tranh, toàn bộ engine INK/Pi/ví/escrow/chat/phòng dịch.
- Khe nối kiểm thử: `NetStore._init(p_simulation_mode, p_content_path, p_comic_path)` cho phép suite nạp fixture `tests/data/seed_library.json` + `tests/data/seed_comics.json`; `tests/sample_drafts.gd` cung cấp bản nháp demo chỉ trong tests.
- Smoke chạy nền tảng: `Summer.exe --headless --path . -s res://tests/run_comic_smoke.gd` — 27 suite, 35.586 check, 0 lỗi (2026-12-03); `tests/empty_boot_probe.gd` 16/16; `tests/comic_reader_probe.gd` 7/7.
- Bug sản xuất sửa cùng đợt: crash `bool(null)` ở `read_stats_state.gd` khi store thiếu `simulation_mode`; `_seed_story`/`_write_back` khôi phục ngữ nghĩa cũ (lượt đọc gốc ghi ngược vào `story.reads`, phần dịch suy ra tất định từ `TRANSLATION_SHARE` + jitter theo hash, không phải dữ liệu mẫu); nhãn cọc dịch vụ "100 INK" cập nhật thành 200 INK khớp `STAKE_INK`; cổng sửa truyện khóa đúng khi STATE_REPORTED (khớp NOTICE L1); 4 chuỗi EN thiếu ở `write_chapter_strings.gd`; thêm QA helper `sim_answer_all()` cho bài thi ngôn ngữ.
- Suite nghỉ hưu: `ink_ledger_smoke.gd` (viết cho `InkLedgerData` demo đã xóa, giữ file làm tham khảo lịch sử) và mục `simulation_cert` chưa từng tồn tại bị gỡ khỏi runner.

## Roster SIM 61 tài khoản (2026-12-03)
- `SimulationLabState` v3: thêm 10 kiểm duyệt viên tiếng Việt (`moderator_vi_11..20`, NATIVE vi ACTIVE), 3 kiểm duyệt viên tiếng Anh (`moderator_en_01..03`, NATIVE en ACTIVE), 10 người đánh giá tiếng Việt (`reviewer_vi_11..20`) và 3 người đánh giá tiếng Anh (`reviewer_en_01..03`). Tổng 61 tài khoản, mỗi tài khoản khởi tạo 2.000 INK (`OPENING_INK`), vốn hệ thống tính động theo `accounts.size()`.
- 7 kiểm duyệt viên Việt mới ở Cấp 2 và 3 ở Cấp 3 (`moderator_tier` trong roster = bậc đích). CẤM đặt tier tay trong app thật: khi kích hoạt tài khoản, `_seed_sandbox_certificates` trong `scripts/app.gd` phát các ca resolving quá khứ (đúng chẩn đoán, đúng hạn) chạy qua `ModeratorRankEngine.record_resolution` — hồ sơ "Cấp bậc" tự thăng cấp đúng ngưỡng thiết kế (15 ca → Cấp 2, 35 ca + 15 ca tại bậc → Cấp 3) kèm event "Thăng cấp" lịch sử.
- Kiểm chứng: `tests/sim_new_accounts_probe.gd` (65 check: roster, chứng chỉ, ví, thăng cấp qua engine cả trong app thật, tự dọn sandbox); `tests/sim_reviewer_center_probe.gd` cập nhật đếm 25 reviewer.
- Chuỗi giao diện "35 tài khoản" đổi thành "61 tài khoản" đồng bộ khóa i18n + 12 ngôn ngữ (`app.gd`, `m_profile.gd`, `m_simulation_lab.gd`, `en_simulation_lab.gd`, `ui_language_glossaries.gd`).

## Hồ sơ + chuông thông báo (đợt 2026-12-03 chiều)
- Tên hiển thị ở "Chỉnh sửa hồ sơ" là duy nhất toàn app: `_display_name_taken()` trong `m_profile.gd` đối chiếu sau khi strip + to_lower với roster SIM (`simulation_lab.accounts`), `store.simulation_account_names`, `creator_author`/`profile_display_name` trong `simulation_user_profiles`, và tên tác giả trên `store.stories`. Trùng → toast "Tên hiển thị đã tồn tại. Hãy chọn tên khác." và chặn lưu; tên đang dùng của chính mình luôn được phép.
- Sau khi liên kết mã mời thành công, panel "MÃ ĐÃ LIÊN KẾT" chỉ còn mã + tên người mời: đã gỡ nút đỏ "Xem hoa hồng trong Ví" và dòng chú thích "Mã mời đã khóa. Hoa hồng 1%…" khỏi `invite_components.gd::_build_linked`.
- Cài đặt thông báo còn MỘT công tắc Bật/Tắt toàn bộ (`notify_all` trong `store.settings`, mặc định luôn bật). Bốn checkbox phân loại và dòng "Chọn loại thông báo…" đã xóa; `NotificationEngine.filter_entries` bỏ chặn theo khóa cũ, chỉ tắt khi `notify_all == false`. Khóa `notify_chapters|deadlines|reports|ink_balance` cũ trong settings đã lưu bị bỏ qua hoàn toàn.
- Chuông ở Khám phá: mỗi entry có `id` ổn định (md5 category|title|detail|at) + `route` (`story` theo slug · `tab` wallet/studio · `report_center`). Badge đỏ trên chuông hiển thị số chưa đọc (9+ khi vượt); chạm thẻ mở đúng giao diện liên quan rồi đánh dấu đã đọc; mỗi thẻ có "Đánh dấu đã đọc" (khi chưa đọc) và "Xóa"; đầu sheet hiện "N thông báo chưa đọc" + nút "Đánh dấu tất cả đã đọc". Trạng thái đọc/ẩn lưu theo tài khoản trong `notify_read_ids`/`notify_dismissed_ids` (`store.settings`).
- Kiểm chứng: `tests/notification_smoke.gd` viết lại theo ngữ nghĩa mới (11/11) + `tests/ui_notification_prefs_probe.gd` (24 check trên app thật, 0 lỗi); umbrella 27 suite 0 lỗi; `layout_overflow_probe` issues=0.

## Top Stake Khám phá xếp theo Boost Score (2026-12-03)
- `ExploreRankingEngine.top_stake_entries` đổi khóa sort từ INK thô sang `boost_score` (= `effective_boost_score` của `StoryStakingEngine.ranking_for`: INK × hệ số kỳ hạn <60d=1x, ≥60d=1,5x, ≥90d=2x, ≥180d=3x, điểm tác giả trần 40%). Hòa boost → lượt đọc giảm dần → tên A–Z (`_by_boost` trong `explore_ranking_engine.gd`).
- Hai bảng vẫn tách bạch: Đẩy hạng truyện xếp theo boost rồi INK cộng đồng; Khám phá giờ cũng lấy boost làm khóa chính. `_by_stake` (INK thô) chỉ còn dùng cho đề cử (`_by_recommendation`).
- Đọc nhiều nhất: `_by_reads` lấy lượt đọc giảm dần làm khóa duy nhất; hòa lượt đọc tách bằng **tên A–Z thuần**, tie-break stake đã bỏ theo yêu cầu người dùng (2026-12-03, check `most_read_tie_uses_title_only`).
- Tests: `explore_smoke` thêm `effective_boost_score` vào stub + case `top_stake_boost_beats_reads` (ít INK + ít đọc nhưng boost cao vẫn nhất; hòa boost + hòa đọc → tên A–Z) — 79/79.

## Cấm viết tắt "KDV" trong giao diện (2026-12-03)
- Mọi chuỗi hiển thị cho người dùng phải ghi đủ "Kiểm duyệt viên", không dùng "KDV". Chuỗi UI duy nhất từng vi phạm — `status_label` trong `report_center_state.gd` — đã đổi thành "Treo đơn · chờ mở Trung tâm (%d/%d Kiểm duyệt viên)".
- Tên fixture/comment trong `tests/report_center_panel_smoke.gd` ("KDV cap doi", "KDV probe"…) không phải UI nên giữ nguyên; nếu thêm chuỗi UI mới có khái niệm moderator thì luôn viết đầy đủ.
- Kiểm chứng: subset `publish_report` 114/114 + `translation_report_routing` 47/47, SMOKE_SUITES_FAILED=0; không test nào pin chuỗi cũ.

## Lý do "Khác" + xem toàn bộ đơn tố cáo ẩn danh (2026-12-03)
- Nhóm lý do tố cáo gốc thứ tư `REASON_OTHER = "OTHER_CUSTOM"` (nhãn "Lý do khác (tự nhập)", chip "Khác", bộ lọc "Lý do khác") xuất hiện ở CẢ hai nguồn gốc (sáng tác gốc và nguồn web2). Người dùng bắt buộc tự nhập ≥ 8 ký tự; dưới ngưỡng bị chặn ngay ở `_update_submit_state` và `submit_report`.
- Mọi đơn "Khác" trên cùng một tác phẩm gộp chung vào MỘT vụ "Lý do khác" (cơ chế cọc 20 INK / ngưỡng 5 đọc giả / hội đồng mù giữ nguyên). Văn bản tự nhập lưu theo từng người trong `reporters[i]["reason_text"]` và ở cấp vụ trong `case["reason_text"]`.
- Tố cáo bản dịch cũng có chip "Khác": `reason_code` thành "translation_other" (vs "translation_quality"), nhãn vụ là "Lý do khác", note tự nhập xuống dòng `reason_text`.
- Kiểm duyệt viên (`state.can_moderate()`) thấy nút "Xem chi tiết %d đơn tố cáo" trong vụ tố cáo (m_report_center + translation_case_ui). Sheet "Toàn bộ đơn tố cáo" hiển thị mỗi đơn là "Ẩn danh #N" + trạng thái cọc + lý do + bằng chứng + phạm vi + thời điểm; TUYỆT ĐỐI không render `user_id` hay tên thật.
- `REASON_FILTERS` thêm "Lý do khác"; `LEGACY_REASON_MAP` nhận "Khác"/"Lý do khác" → OTHER_CUSTOM.
- Probe UI `tests/ui_report_other_detail_probe.gd` phải ép `AppLanguage.set_code("vi")` sau khi boot (mặc định app là "en" nên chuỗi VI bị dịch làm hỏng so khớp).
- Kiểm chứng: publish_report 119/119 (thêm 5 check gộp vụ "Khác"), translation_report_routing 47/47, probe 26/26.
