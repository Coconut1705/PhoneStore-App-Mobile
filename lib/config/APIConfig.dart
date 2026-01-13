class APIConfig {
  // 1. CHỈ CẦN SỬA LINK Ở ĐÂY LÀ ĂN CHO TOÀN BỘ APP
  static const String domain = "https://oldorangegrape60.conveyor.cloud";

  // 2. Base URL cho API (Thường là domain + /api)
  static const String baseUrl = "$domain/api";

  // 3. Các Endpoint chi tiết
  static const String loginEndpoint = "$baseUrl/Auth/login";
  static const String registerEndpoint = "$baseUrl/Auth/register";
  static const String productsEndpoint = "$baseUrl/Products";
  static String deleteProductEndpoint(int id) => "$baseUrl/Products/$id";
  static const String uploadEndpoint = "$baseUrl/Upload/image";

  // 4. Header mặc định
  static Map<String, String> getHeaders(String? token) {
    return {
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }

  // --- [QUAN TRỌNG] HÀM TỰ ĐỘNG SỬA LINK ẢNH ---
  // Hàm này sẽ biến "https://localhost:7151/images/abc.jpg"
  static String fixImageUrl(String rawUrl) {
    if (rawUrl.isEmpty) return "";

    // Nếu link đã chứa domain xịn rồi thì thôi
    if (rawUrl.contains(domain)) return rawUrl;

    // Nếu link chứa localhost (do Backend trả về sai), ta sửa lại
    if (rawUrl.contains("localhost")) {
      // Tìm vị trí bắt đầu của "/images"
      int index = rawUrl.indexOf("/images");
      if (index != -1) {
        // Cắt lấy phần đuôi: /images/abc.jpg
        String path = rawUrl.substring(index);
        // Ghép với domain xịn: https://...conveyor.cloud/images/abc.jpg
        return "$domain$path";
      }
    }

    // Trường hợp ảnh local hoặc link khác thì giữ nguyên
    return rawUrl;
  }
}