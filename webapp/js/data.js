/* Dữ liệu mẫu cho bản demo. Toàn bộ nội dung truyện do trợ lý viết, không lấy từ nguồn khác. */
(function () {
  const users = [
    { id: 'u-reader', name: 'Minh Anh', role: 'reader', handle: '@minhanh', hue: '#5a6f63' },
    { id: 'u-2', name: 'Hoàng Nam', role: 'reader', handle: '@hoangnam', hue: '#4b5d7a' },
    { id: 'u-3', name: 'Thảo Vy', role: 'reader', handle: '@thaovy', hue: '#7a4b5d' },
    { id: 'u-4', name: 'Gia Hân', role: 'reader', handle: '@giahan', hue: '#6a5a3d' },
    { id: 'u-5', name: 'Quốc Bảo', role: 'reader', handle: '@quocbao', hue: '#3d5a6a' },
    { id: 'u-6', name: 'Lan Chi', role: 'reader', handle: '@lanchi', hue: '#5d4b7a' },
    { id: 'a-havu', name: 'Hạ Vũ', role: 'author', handle: '@havu', hue: '#2f4a3f' },
    { id: 'a-moc', name: 'Trần Mộc', role: 'author', handle: '@tranmoc', hue: '#6a3d33' },
    { id: 'a-lin', name: 'Linh San', role: 'author', handle: '@linhsan', hue: '#3d4a6a' },
    { id: 'a-donam', name: 'Đỗ Nam', role: 'author', handle: '@donam', hue: '#4a4a3a' },
    { id: 'u-admin', name: 'Quản trị Nét Chữ', role: 'admin', handle: '@admin', hue: '#2b2118' }
  ];

  const authors = [
    { userId: 'a-havu', penName: 'Hạ Vũ', bio: 'Viết về những người ở lại sau khi thành phố đổi thay. Đã xuất bản 3 tập truyện ngắn.', kyc: 'approved', bank: 'Vietcombank •••• 4821', followers: 12840, featured: true },
    { userId: 'a-moc', penName: 'Trần Mộc', bio: 'Lãng mạn, học đường, và những mùa hè không trọn vẹn.', kyc: 'approved', bank: 'Techcombank •••• 7734', followers: 9310, featured: true },
    { userId: 'a-lin', penName: 'Linh San', bio: 'Thế giới kỳ ảo phương Nam. Truyện dài, cập nhật thứ Bảy hằng tuần.', kyc: 'pending', bank: null, followers: 6720, featured: true },
    { userId: 'a-donam', penName: 'Đỗ Nam', bio: 'Đời thường, gia đình, và những bữa cơm còn ấm.', kyc: 'approved', bank: 'BIDV •••• 3390', followers: 4150, featured: false }
  ];

  const stories = [
    {
      id: 's1', slug: 'nguoi-giu-den-bien', title: 'Người Giữ Đèn Biển', authorId: 'a-havu',
      genre: 'Trinh thám', tags: ['Đô thị', 'Bí ẩn', 'Tâm lý'], status: 'ongoing', featured: true,
      synopsis: 'Mười năm sau cái chết của người cha giữ đèn, Hà trở về thị trấn biển với một tập giấy tờ không ai ký tên.\n\nCàng đọc, cô càng thấy ngọn hải đăng không chỉ soi đường cho tàu. Nó còn giữ lại những chuyện mà cả thị trấn đã đồng lòng quên.',
      c1: '#3f5a52', c2: '#16241f', glyph: 'Đ', reads: 128400, rating: 4.8, ratingCount: 2310,
      freeCount: 3, price: 2500, hero: 'Hà', place: 'ngọn hải đăng cũ', updated: '2026-11-18',
      chapterTitles: ['Đèn không tắt', 'Người đàn ông mang giày ướt', 'Bản danh sách năm ấy', 'Mùi muối trên giấy', 'Đêm thứ bảy ở bến cảng', 'Người ký tên thứ mười hai', 'Biển lặng trước giông'],
      body: [
        'Hà xuống xe lúc bốn giờ sáng. Thị trấn vẫn ngủ, chỉ có tiếng sóng đập đều vào mạn đá như ai đó gõ cửa rất kiên nhẫn. Mười năm rồi, mùi cá khô và dầu máy vẫn chưa chịu rời khỏi bến.',
        'Cô đi bộ theo con dốc quen thuộc lên ngọn hải đăng. Đèn vẫn quay, chậm và vàng, cắt một vòng sáng qua mặt biển rồi trả lại bóng tối. Có người đã thay bóng đèn, nhưng không ai sửa cái ghế gỗ nơi cha cô từng ngồi.',
        'Trên bậc thềm thứ mười hai có một chiếc phong bì. Không tem, không địa chỉ, chỉ có tên cô viết bằng mực xanh, nét chữ run như người viết đã rất mệt. Bên trong là một tờ giấy bị nước biển làm nhòe, và một hàng số còn đọc được: tọa độ của chính nơi này.'
      ]
    },
    {
      id: 's2', slug: 'mua-ha-khong-co-mua', title: 'Mùa Hạ Không Có Mưa', authorId: 'a-moc',
      genre: 'Lãng mạn', tags: ['Học đường', 'Thanh xuân', 'Nhẹ nhàng'], status: 'ongoing', featured: true,
      synopsis: 'Năm cuối cấp, lớp 12A3 mất đi cây phượng già trong sân trường. Cũng năm đó, Vy nhận được một chồng thư chưa từng được gửi.\n\nNgười viết là bạn cùng bàn — người mà cô đã lặng lẽ nhìn suốt ba năm, và người đã học cách im lặng giỏi hơn cả cô.',
      c1: '#c58a6a', c2: '#7a3f38', glyph: 'H', reads: 96300, rating: 4.7, ratingCount: 1840,
      freeCount: 2, price: 2000, hero: 'Vy', place: 'sân trường cũ', updated: '2026-11-19',
      chapterTitles: ['Cây phượng bị đốn', 'Thư không gửi', 'Ghế số bảy', 'Cơn mưa đầu tiên', 'Người đứng dưới hiên', 'Tháng Sáu không có lời tạm biệt'],
      body: [
        'Vy nhớ hôm ấy trời không mưa, dù cả tuần trước đó mưa đều như ai đó quên tắt vòi. Cây phượng già đổ xuống rất chậm, như thể nó cũng muốn xin thêm vài giây để nhìn lại sân trường.',
        'Thầy giám thị cho nghỉ tiết. Cả lớp ùa ra hành lang, đứa chụp ảnh, đứa khóc, đứa chỉ đứng im. Vy đứng cạnh cửa sổ lớp 12A3, tay giữ chặt cuốn vở nháp, và nghe thấy tiếng bút bi bấm liên tục phía sau lưng.',
        'Khi quay lại, trên bàn cô có một phong bì giấy can, mép gấp rất thẳng. Trên đó chỉ ghi một dòng: “Mở khi hết cấp ba.” Nét chữ ấy cô đã nhìn suốt ba năm, ở góc vở, ở bảng phân công trực nhật, ở những tờ giấy nháp bị xé đôi.'
      ]
    },
    {
      id: 's3', slug: 'ban-do-nhung-ngay-da-mat', title: 'Bản Đồ Những Ngày Đã Mất', authorId: 'a-lin',
      genre: 'Phiêu lưu', tags: ['Kỳ ảo', 'Khám phá', 'Bản đồ'], status: 'ongoing', featured: true,
      synopsis: 'Một tấm bản đồ vẽ bằng mực muối, chỉ hiện lên khi trời chuyển giông.\n\nNó dẫn đến vùng đất mà người ta chỉ có thể bước vào bằng ký ức của người khác — và mỗi lần đi qua, một ký ức của chính mình sẽ bị lấy đi làm phí đường.',
      c1: '#4d6a7a', c2: '#1e2c38', glyph: 'B', reads: 74100, rating: 4.6, ratingCount: 1220,
      freeCount: 2, price: 2500, hero: 'Thiên', place: 'căn gác của người vẽ bản đồ', updated: '2026-11-17',
      chapterTitles: ['Tấm bản đồ mực muối', 'Cửa hàng không có chủ', 'Người dẫn đường thứ nhất', 'Ký ức làm phí', 'Thị trấn bị vẽ sai', 'Đứa trẻ biết tên tất cả các con sông'],
      body: [
        'Thiên tìm thấy tấm bản đồ trong ngăn kéo thứ ba của một căn gác không khoá. Trời đang chuyển giông, và trên tờ giấy trắng bắt đầu hiện ra những đường nét màu xám bạc, như hơi nước đọng lại thành hình.',
        'Đó không phải bản đồ của một nơi nào cậu từng biết. Có những con sông chảy thành vòng tròn, có một ngọn núi được vẽ hai lần ở hai chỗ khác nhau, và ở góc dưới cùng là dòng chữ nhỏ: “Vào bằng ký ức, ra bằng quên.”',
        'Người vẽ bản đồ ngồi ở bậc thềm, tay áo ướt đẫm, mắt nhìn về phía chân trời nơi mưa chưa tới. Bà nói với Thiên một câu duy nhất, giọng như đang đọc lại điều gì đó đã thuộc lòng từ rất lâu: “Cháu sẽ quên thứ cháu yêu nhất. Ai cũng vậy.”'
      ]
    },
    {
      id: 's4', slug: 'quan-tra-cua-ba-ngoai', title: 'Quán Trà Của Bà Ngoại', authorId: 'a-donam',
      genre: 'Đời thường', tags: ['Chữa lành', 'Gia đình', 'Ẩm thực'], status: 'ongoing', featured: false,
      synopsis: 'Một quán trà nhỏ ở cuối hẻm, mở từ bốn giờ sáng, không bao giờ treo biển giá.\n\nNgười ta đến vì trà, ở lại vì bà ngoại luôn hỏi đúng câu cần hỏi, và rời đi với một chén nữa trên tay.',
      c1: '#8a7a4a', c2: '#3d3622', glyph: 'Q', reads: 51200, rating: 4.9, ratingCount: 980,
      freeCount: 6, price: 0, hero: 'Phúc', place: 'quán trà cuối hẻm', updated: '2026-11-16',
      chapterTitles: ['Bốn giờ sáng', 'Chén thứ hai', 'Người khách không nói gì', 'Cái bàn sửa ba lần', 'Mùi trà trên tay áo'],
      body: [
        'Quán mở lúc bốn giờ, trước cả khi tiếng xe rác đi qua hẻm. Phúc bắc cái ghế nhựa ra trước cửa, ngồi chờ nước sôi, và nghe bà ngoại kể lại chuyện cũ bằng giọng đều đều như đang đếm hạt đậu.',
        'Bà không bao giờ treo biển giá. Người lạ hỏi bao nhiêu, bà chỉ cười: “Uống đi rồi tính.” Có người trả hai mươi nghìn, có người bỏ lại tờ năm trăm, bà cũng chẳng đếm. Bà bảo trà ngon nhất là trà uống lúc còn đang nghĩ chuyện khác.',
        'Sáng ấy có một người đàn ông ngồi ở bàn góc từ rất sớm, gọi một chén rồi không uống. Ông nhìn ra hẻm, hai tay ôm chén như ôm một thứ gì dễ vỡ. Bà ngoại rót thêm nước, đặt xuống, và hỏi một câu rất nhỏ: “Về rồi à?”'
      ]
    },
    {
      id: 's5', slug: 'ke-san-ky-uc', title: 'Kẻ Săn Ký Ức', authorId: 'a-havu',
      genre: 'Khoa học viễn tưởng', tags: ['Tương lai', 'Trinh thám', 'Công nghệ'], status: 'ongoing', featured: false,
      synopsis: 'Năm 2079, ký ức trở thành một loại hàng hoá có giá niêm yết.\n\nNhưng có những ký ức không được phép bán — và có người kiếm sống bằng cách tìm lại chúng cho những người đã quên mình từng có.',
      c1: '#4a4a6a', c2: '#171726', glyph: 'K', reads: 88700, rating: 4.5, ratingCount: 1410,
      freeCount: 2, price: 3000, hero: 'Lâm', place: 'chợ ký ức tầng hầm', updated: '2026-11-15',
      chapterTitles: ['Chợ tầng hầm', 'Người bán nỗi sợ', 'Đoạn ghi số 44', 'Khách hàng không có mặt', 'Thứ không ai muốn nhớ'],
      body: [
        'Tầng hầm chợ ký ức sáng bằng đèn huỳnh quang xanh, thứ ánh sáng làm mọi khuôn mặt trông như vừa bị ai đó lau mất một lớp. Lâm đi dọc dãy quầy, tay đút túi, nghe những đoạn ghi chào mời phát ra từ loa nhỏ.',
        '“Ký ức một mùa hè, nguyên bản, chưa qua chỉnh sửa.” “Ký ức mối tình đầu, có thể mua lẻ từng đêm.” Người mua ở đây không tìm sự thật. Họ tìm một cảm giác đủ giống để ngủ được.',
        'Cô gái đứng ở quầy số bảy đưa cho anh một thẻ nhớ không nhãn. Cô nói cô muốn tìm lại một buổi chiều, nhưng không nhớ buổi chiều ấy có ai. Lâm cắm thẻ vào máy đọc, và trên màn hình hiện ra một căn phòng mà anh biết rõ hơn bất cứ nơi nào trên đời.'
      ]
    },
    {
      id: 's6', slug: 'song-khong-chay-nguoc', title: 'Sông Không Chảy Ngược', authorId: 'a-donam',
      genre: 'Lịch sử', tags: ['Gia đình', 'Ký ức', 'Miền Tây'], status: 'completed', featured: false,
      synopsis: 'Ba thế hệ một gia đình miền Tây, và một con sông đã đổi dòng ba lần trong bảy mươi năm.\n\nNgười kể chuyện là cô con gái út, người duy nhất còn nhớ tên cũ của bến đò.',
      c1: '#5a6a4a', c2: '#242c1c', glyph: 'S', reads: 39400, rating: 4.8, ratingCount: 720,
      freeCount: 4, price: 2000, hero: 'Hạnh', place: 'bến đò cũ', updated: '2026-11-12',
      chapterTitles: ['Bến đò không còn tên', 'Mùa nước nổi', 'Người đi không trở lại', 'Ngôi nhà sửa ba lần', 'Dòng sông đổi hướng'],
      body: [
        'Hạnh về quê đúng mùa nước nổi. Con đường đất trước nhà đã thành một dải nước đục, người ta đi lại bằng xuồng, chó nhà hàng xóm bơi qua bờ bên kia như một thói quen đã lâu.',
        'Bà ngoại cô vẫn nhớ tên cũ của bến đò, thứ tên không còn trên bản đồ. Bà bảo ngày xưa muốn qua sông phải gọi thật to, vì người lái đò ngồi dưới gốc dừa, nghe tiếng nước lớn hơn tiếng người.',
        'Trong tủ gỗ có một cuốn sổ bìa cứng, ghi chép từng chuyến đò, từng người khách, bằng nét chữ nhỏ và đều. Trang cuối cùng dừng ở một ngày tháng Chín, và dòng ghi chú duy nhất còn lại là: “Hôm nay sông chảy ngược, chờ mai.”'
      ]
    },
    {
      id: 's7', slug: 'thanh-pho-ngu-trong-mua', title: 'Thành Phố Ngủ Trong Mưa', authorId: 'a-moc',
      genre: 'Trinh thám', tags: ['Noir', 'Đô thị', 'Bí ẩn'], status: 'ongoing', featured: false,
      synopsis: 'Ba vụ mất tích trong bốn tháng, cùng xảy ra vào những đêm mưa lớn nhất.\n\nMột phóng viên ảnh nghiệp dư bắt đầu chụp lại những ô cửa sáng đèn, và nhận ra có một ô cửa luôn sáng dù căn hộ đã bỏ trống từ lâu.',
      c1: '#3a4a5a', c2: '#141c24', glyph: 'T', reads: 63100, rating: 4.4, ratingCount: 860,
      freeCount: 2, price: 2500, hero: 'Khang', place: 'khu chung cư cũ', updated: '2026-11-19',
      chapterTitles: ['Đêm mưa thứ nhất', 'Ô cửa luôn sáng', 'Người gác cổng số 3', 'Bức ảnh không có người', 'Tầng mười ba'],
      body: [
        'Khang chụp thành phố vào những đêm mưa, vì mưa làm mọi thứ trông như có thêm một lớp ký ức phủ lên. Anh thích ánh đèn ướt, thích những vệt nước chảy thành đường trên kính.',
        'Đêm thứ ba mươi, anh phát hiện ô cửa sổ tầng mười ba của khu chung cư cũ vẫn sáng, dù cả tòa nhà đã cắt điện từ tháng trước. Trong ảnh, bên trong ô cửa có một vệt trắng mờ, giống bóng người đang đứng quay lưng.',
        'Anh phóng to bức ảnh đến khi hạt nhiễu vỡ ra thành từng ô vuông. Ở góc dưới, trên khung cửa, có một dòng chữ nhỏ như được viết bằng ngón tay lên hơi nước: “Đừng chụp tôi.”'
      ]
    },
    {
      id: 's8', slug: 'hoc-vien-bong-dem', title: 'Học Viện Bóng Đêm', authorId: 'a-lin',
      genre: 'Kỳ ảo', tags: ['Học đường', 'Phép thuật', 'Phiêu lưu'], status: 'ongoing', featured: false,
      synopsis: 'Học viện chỉ mở cổng khi trời tối, và chỉ nhận những người có thể nhìn thấy thứ người khác không thấy.\n\nNăm thứ nhất, Mai nhìn thấy một hành lang không có trên bản đồ trường. Nó dẫn thẳng vào ký túc xá nam — nơi một học sinh đã mất tích mười năm trước.',
      c1: '#5a3a6a', c2: '#1e1226', glyph: 'H', reads: 110400, rating: 4.6, ratingCount: 2050,
      freeCount: 3, price: 2000, hero: 'Mai', place: 'hành lang phía đông', updated: '2026-11-20',
      chapterTitles: ['Cổng mở lúc mười hai giờ', 'Hành lang không có trên bản đồ', 'Giáo sư dạy môn Quên', 'Ký túc xá số bốn', 'Đêm thi đầu tiên'],
      body: [
        'Mai đến học viện vào đúng đêm trăng không mọc. Cổng sắt mở ra mà không có ai đẩy, và tiếng bước chân của cô vang lên trong sân như vọng lại từ một tòa nhà khác.',
        'Danh sách lớp dán ở hành lang chính có bốn trăm hai mươi sáu cái tên. Cô đếm ba lần, lần nào cũng ra bốn trăm hai mươi bảy, dù tờ giấy chỉ dài có hai trang.',
        'Đêm thứ ba, cô đi lạc sang phía đông, nơi có một hành lang hẹp mà bản đồ trường không hề vẽ. Đèn ở đó sáng màu mật ong, và ở cuối hành lang có một cánh cửa mở hé, bên trong vọng ra tiếng ai đó đang đọc bài rất khẽ, đúng nhịp như đang chờ cô đến nghe.'
      ]
    }
  ];

  const comments = [
    { id: 'c1', chapterKey: 's1-1', userId: 'u-2', body: 'Đoạn phong bì ở bậc thềm đọc mà nổi da gà. Tác giả giỏi giữ nhịp ghê.', likes: 34, at: '2 giờ trước' },
    { id: 'c2', chapterKey: 's1-1', userId: 'u-3', body: 'Mình đọc chương 1 lúc 1h sáng, sai lầm lớn. Hóng chương 2.', likes: 21, at: '4 giờ trước' },
    { id: 'c3', chapterKey: 's1-1', userId: 'a-donam', body: 'Chi tiết “ghế gỗ không ai sửa” rất hay. Nhỏ thôi mà đủ thấy mười năm.', likes: 12, at: '5 giờ trước' },
    { id: 'c4', chapterKey: 's2-1', userId: 'u-4', body: 'Cây phượng đổ chậm như muốn xin thêm vài giây — câu này mình đọc lại ba lần.', likes: 48, at: '6 giờ trước' },
    { id: 'c5', chapterKey: 's8-1', userId: 'u-5', body: 'Bốn trăm hai mươi sáu hay bốn trăm hai mươi bảy? Tác giả chơi chiêu này ác thật.', likes: 27, at: '1 ngày trước' }
  ];

  const reports = [
    { id: 'r1', storyId: 's7', chapterId: null, reporter: 'u-3', reason: 'copyright', detail: 'Nghi vấn sao chép nguyên chương 1 từ một truyện đã đăng trên diễn đàn khác năm 2021.', status: 'open', at: '2026-11-19 21:40' },
    { id: 'r2', storyId: 's3', chapterId: null, reporter: 'u-2', reason: 'other', detail: 'Mô tả truyện có nội dung không phù hợp với độ tuổi 13+.', status: 'open', at: '2026-11-18 09:12' }
  ];

  const config = {
    authorShare: 0.88,
    holdingDays: 10,
    minPayout: 100000,
    taxRate: 0,
    gatewayFee: 0.0165,
    tipAuthorShare: 0.95
  };

  const notifications = [
    { id: 'n1', userId: 'u-reader', text: 'Hạ Vũ vừa đăng chương 3: “Bản danh sách năm ấy”', at: '12 phút trước', href: '#/doc/nguoi-giu-den-bien/3' },
    { id: 'n2', userId: 'u-reader', text: 'Trần Mộc vừa đăng chương 2: “Thư không gửi”', at: '2 giờ trước', href: '#/doc/mua-ha-khong-co-mua/2' },
    { id: 'n3', userId: 'u-reader', text: 'Linh San vừa đăng chương 2: “Cửa hàng không có chủ”', at: '1 ngày trước', href: '#/doc/ban-do-nhung-ngay-da-mat/2' }
  ];

  window.SEED = { users, authors, stories, comments, reports, config, notifications };
})();
