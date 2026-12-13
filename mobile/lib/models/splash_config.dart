class SplashConfig {
  final String imageUrl;

  SplashConfig({
    required this.imageUrl,
  });

  factory SplashConfig.fromJson(
    Map<String, dynamic> json,
  ) {
    return SplashConfig(
      imageUrl: json['imageUrl']?.toString() ?? '',
    );
  }
}
