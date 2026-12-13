import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

import '../config/api_config.dart';
import '../models/api_response.dart';
import '../models/food.dart';
import '../models/splash_config.dart';
import '../cart/cart_item.dart';

// ============================================================
// LOGIN RESULT
// ============================================================

class LoginResult {
  final bool success;
  final String message;
  final String? email;
  final bool isAdmin;

  const LoginResult({
    required this.success,
    required this.message,
    this.email,
    this.isAdmin = false,
  });

  factory LoginResult.fromMap(
    Map<String, dynamic> data, {
    int? statusCode,
  }) {
    final successValue = data['success'];

    final bool success =
        successValue == true ||
        successValue == 'true' ||
        successValue == 1;

    return LoginResult(
      success: success,
      message:
          data['message']?.toString() ??
          (statusCode != null
              ? 'Server returned HTTP $statusCode'
              : 'Login failed'),
      email:
          data['email']?.toString() ??
          data['user']?['email']?.toString(),
      isAdmin:
          data['isAdmin'] == true ||
          data['is_admin'] == true ||
          data['role']?.toString().toLowerCase() == 'admin' ||
          data['user']?['isAdmin'] == true ||
          data['user']?['is_admin'] == true ||
          data['user']?['role']?.toString().toLowerCase() == 'admin',
    );
  }
}

// ============================================================
// API SERVICE
// ============================================================

class ApiService {
  // ============================================================
  // BASE URL
  // ============================================================

  static const String _rawBaseUrl =
      'https://machinery-stunning-foods-opposition.trycloudflare.com';

  static String get baseUrl => _rawBaseUrl.trim();

  // ============================================================
  // LOGIN
  // ============================================================

  static Future<LoginResult> login(
    String email,
    String password,
  ) async {
    final cleanEmail = email.trim();
    final cleanBaseUrl = baseUrl;

    final uri = Uri.parse('$cleanBaseUrl/api/login');

    debugPrint('');
    debugPrint('========================================');
    debugPrint('LOGIN REQUEST');
    debugPrint('URL: $uri');
    debugPrint('EMAIL: $cleanEmail');
    debugPrint('========================================');

    try {
      final response = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'email': cleanEmail,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint('LOGIN STATUS: ${response.statusCode}');
      debugPrint('LOGIN BODY: ${response.body}');

      final data = _decodeJson(response.body);

      // --------------------------------------------------------
      // SUCCESS
      // --------------------------------------------------------

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        if (data == null) {
          return const LoginResult(
            success: false,
            message: 'Server returned invalid JSON',
          );
        }

        return LoginResult.fromMap(
          data,
          statusCode: response.statusCode,
        );
      }

      // --------------------------------------------------------
      // HTTP 502
      // --------------------------------------------------------

      if (response.statusCode == 502) {
        return const LoginResult(
          success: false,
          message:
              'Server returned HTTP 502.\n\n'
              'The Cloudflare tunnel is reachable, '
              'but the backend server is not returning a valid response.\n\n'
              'Please check that your backend API is running '
              'and that the Cloudflare tunnel points to the correct port.',
        );
      }

      // --------------------------------------------------------
      // HTTP 503
      // --------------------------------------------------------

      if (response.statusCode == 503) {
        return const LoginResult(
          success: false,
          message:
              'Server returned HTTP 503.\n\n'
              'The backend service is currently unavailable. '
              'Please make sure the API server is running.',
        );
      }

      // --------------------------------------------------------
      // HTTP 504
      // --------------------------------------------------------

      if (response.statusCode == 504) {
        return const LoginResult(
          success: false,
          message:
              'Server returned HTTP 504.\n\n'
              'The backend server did not respond in time. '
              'Please check the API server and Cloudflare tunnel.',
        );
      }

      // --------------------------------------------------------
      // OTHER HTTP ERRORS
      // --------------------------------------------------------

      if (data != null) {
        final result = LoginResult.fromMap(
          data,
          statusCode: response.statusCode,
        );

        return LoginResult(
          success: false,
          message: result.message,
          email: result.email,
          isAdmin: result.isAdmin,
        );
      }

      return LoginResult(
        success: false,
        message:
            'Login failed: HTTP ${response.statusCode}',
      );
    } on SocketException catch (e) {
      debugPrint('LOGIN SOCKET ERROR: $e');

      return const LoginResult(
        success: false,
        message:
            'Unable to connect to the server.\n\n'
            'Please check that the backend server and '
            'Cloudflare tunnel are running.',
      );
    } on http.ClientException catch (e) {
      debugPrint('LOGIN CLIENT ERROR: $e');

      return LoginResult(
        success: false,
        message:
            'HTTP client error: $e',
      );
    } catch (e, stackTrace) {
      debugPrint('LOGIN ERROR: $e');
      debugPrint('$stackTrace');

      return LoginResult(
        success: false,
        message: 'Unable to connect to server: $e',
      );
    }
  }

  // ============================================================
  // TAB 1
  // ============================================================

  static Future<ApiResponse> getTab1() async {
    return _get(ApiConfig.tab1Url);
  }

  // ============================================================
  // FOOD
  // ============================================================

  static Future<List<Food>> getFood({
    int page = 0,
    int size = 20,
  }) async {
    return _getProducts(
      ApiConfig.tab1FoodUrl,
      page: page,
      size: size,
      endpointName: 'FOOD',
    );
  }

  // ============================================================
  // GEE
  // ============================================================

  static Future<List<Food>> getGee({
    int page = 0,
    int size = 20,
  }) async {
    return _getProducts(
      ApiConfig.tab1GeeUrl,
      page: page,
      size: size,
      endpointName: 'GEE',
    );
  }

  // ============================================================
  // NUTS
  // ============================================================

  static Future<List<Food>> getNuts({
    int page = 0,
    int size = 20,
  }) async {
    return _getProducts(
      ApiConfig.tab1NutsUrl,
      page: page,
      size: size,
      endpointName: 'NUTS',
    );
  }

  // ============================================================
  // UPDATE FOOD
  // ============================================================

  static Future<Food> updateFood(
    int id,
    String name,
    String description,
    double price,
  ) async {
    return _updateProduct(
      ApiConfig.tab1FoodUrl,
      id,
      name,
      description,
      price,
      endpointName: 'FOOD',
    );
  }

  // ============================================================
  // UPDATE GEE
  // ============================================================

  static Future<Food> updateGee(
    int id,
    String name,
    String description,
    double price,
  ) async {
    return _updateProduct(
      ApiConfig.tab1GeeUrl,
      id,
      name,
      description,
      price,
      endpointName: 'GEE',
    );
  }

  // ============================================================
  // UPDATE NUTS
  // ============================================================

  static Future<Food> updateNuts(
    int id,
    String name,
    String description,
    double price,
  ) async {
    return _updateProduct(
      ApiConfig.tab1NutsUrl,
      id,
      name,
      description,
      price,
      endpointName: 'NUTS',
    );
  }

  // ============================================================
  // UPLOAD FOOD IMAGE
  // ============================================================

  static Future<String> uploadFoodImage(
    int foodId,
    File imageFile,
  ) async {
    final url = Uri.parse(
      '${ApiConfig.tab1FoodUrl}/$foodId/image',
    );

    debugPrint('========================================');
    debugPrint('UPLOAD FOOD IMAGE');
    debugPrint('URL: $url');
    debugPrint('FOOD ID: $foodId');
    debugPrint('FILE: ${imageFile.path}');
    debugPrint('========================================');

    try {
      final mimeType =
          lookupMimeType(imageFile.path) ?? 'image/jpeg';

      final mimeParts = mimeType.split('/');

      final request = http.MultipartRequest(
        'POST',
        url,
      );

      request.headers['Accept'] = 'application/json';

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
          contentType: MediaType(
            mimeParts[0],
            mimeParts.length > 1 ? mimeParts[1] : 'jpeg',
          ),
        ),
      );

      final streamedResponse = await request.send();

      final response =
          await http.Response.fromStream(streamedResponse);

      debugPrint(
        'UPLOAD IMAGE STATUS: ${response.statusCode}',
      );

      debugPrint(
        'UPLOAD IMAGE BODY: ${response.body}',
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201) {
        throw Exception(
          'Failed to upload food image: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      if (response.body.trim().isEmpty) {
        throw Exception(
          'Image upload succeeded but backend returned empty response',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        final imageUrl = decoded['imageUrl'];

        if (imageUrl is String &&
            imageUrl.trim().isNotEmpty) {
          return imageUrl;
        }

        final snakeCaseUrl = decoded['image_url'];

        if (snakeCaseUrl is String &&
            snakeCaseUrl.trim().isNotEmpty) {
          return snakeCaseUrl;
        }
      }

      throw Exception(
        'Invalid image upload response: imageUrl not found',
      );
    } catch (e, stackTrace) {
      debugPrint('========================================');
      debugPrint('UPLOAD FOOD IMAGE ERROR');
      debugPrint('ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');
      debugPrint('========================================');

      rethrow;
    }
  }

  // ============================================================
  // COMMON PRODUCT GET
  // ============================================================

  static Future<List<Food>> _getProducts(
    String baseUrl, {
    required int page,
    required int size,
    required String endpointName,
  }) async {
    final url = Uri.parse(baseUrl).replace(
      queryParameters: {
        'page': page.toString(),
        'size': size.toString(),
      },
    );

    debugPrint('========================================');
    debugPrint('GET $endpointName');
    debugPrint('PAGE: $page');
    debugPrint('SIZE: $size');
    debugPrint('URL: $url');
    debugPrint('========================================');

    try {
      final response = await http
          .get(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'GET $endpointName STATUS: ${response.statusCode}',
      );

      debugPrint(
        'GET $endpointName BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          '$endpointName failed with HTTP 502. '
          'Cloudflare reached the tunnel but the backend '
          'returned an invalid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load $endpointName: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw Exception(
          'Invalid $endpointName response: expected JSON array',
        );
      }

      final products = decoded.map<Food>((item) {
        if (item is! Map<String, dynamic>) {
          throw Exception(
            'Invalid $endpointName item: expected JSON object',
          );
        }

        return Food.fromJson(item);
      }).toList();

      return products;
    } catch (e, stackTrace) {
      debugPrint('GET $endpointName ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // COMMON PRODUCT UPDATE
  // ============================================================

  static Future<Food> _updateProduct(
    String baseUrl,
    int id,
    String name,
    String description,
    double price, {
    required String endpointName,
  }) async {
    final url = Uri.parse('$baseUrl/$id');

    debugPrint('========================================');
    debugPrint('UPDATE $endpointName');
    debugPrint('URL: $url');
    debugPrint('ID: $id');
    debugPrint('NAME: $name');
    debugPrint('DESCRIPTION: $description');
    debugPrint('PRICE: $price');
    debugPrint('========================================');

    try {
      final response = await http
          .put(
            url,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'name': name,
              'description': description,
              'price': price,
            }),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'UPDATE $endpointName STATUS: ${response.statusCode}',
      );

      debugPrint(
        'UPDATE $endpointName BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Update $endpointName failed with HTTP 502. '
          'Cloudflare reached the tunnel but the backend '
          'returned an invalid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to update $endpointName: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception(
          'Invalid update response: expected JSON object',
        );
      }

      return Food.fromJson(decoded);
    } catch (e, stackTrace) {
      debugPrint('UPDATE $endpointName ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CART - GET
  // ============================================================

  static Future<List<CartItem>> getCart(
    String email,
  ) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/cart',
      queryParameters: {
        'email': email,
      },
    );

    debugPrint('========================================');
    debugPrint('GET CART');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('========================================');

    try {
      final response = await http
          .get(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'GET CART STATUS: ${response.statusCode}',
      );

      debugPrint(
        'GET CART BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to load cart: HTTP 502. '
          'The Cloudflare tunnel reached the backend '
          'but the backend returned an invalid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load cart: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw Exception(
          'Invalid cart response: expected JSON array',
        );
      }

      return decoded.map<CartItem>((item) {
        if (item is! Map<String, dynamic>) {
          throw Exception(
            'Invalid cart item: expected JSON object',
          );
        }

        return CartItem.fromJson(item);
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('GET CART ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CART - ADD
  // ============================================================

  static Future<CartItem> addToCart({
    required String email,
    required int foodId,
    int quantity = 1,
  }) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/cart',
      queryParameters: {
        'email': email,
        'foodId': foodId.toString(),
        'quantity': quantity.toString(),
      },
    );

    debugPrint('========================================');
    debugPrint('ADD TO CART');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('FOOD ID: $foodId');
    debugPrint('QUANTITY: $quantity');
    debugPrint('========================================');

    try {
      final response = await http
          .post(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'ADD TO CART STATUS: ${response.statusCode}',
      );

      debugPrint(
        'ADD TO CART BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to add to cart: HTTP 502. '
          'The backend behind Cloudflare is not returning '
          'a valid response.',
        );
      }

      if (response.statusCode != 200 &&
          response.statusCode != 201) {
        throw Exception(
          'Failed to add to cart: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception(
          'Invalid add-to-cart response: expected JSON object',
        );
      }

      return CartItem.fromJson(decoded);
    } catch (e, stackTrace) {
      debugPrint('ADD TO CART ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CART - UPDATE QUANTITY
  // ============================================================

  static Future<CartItem> updateCartQuantity({
    required String email,
    required int foodId,
    required int quantity,
  }) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/cart',
      queryParameters: {
        'email': email,
        'foodId': foodId.toString(),
        'quantity': quantity.toString(),
      },
    );

    debugPrint('========================================');
    debugPrint('UPDATE CART QUANTITY');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('FOOD ID: $foodId');
    debugPrint('QUANTITY: $quantity');
    debugPrint('========================================');

    try {
      final response = await http
          .put(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'UPDATE CART STATUS: ${response.statusCode}',
      );

      debugPrint(
        'UPDATE CART BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to update cart: HTTP 502. '
          'The backend behind Cloudflare is not returning '
          'a valid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to update cart: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception(
          'Invalid update-cart response: expected JSON object',
        );
      }

      return CartItem.fromJson(decoded);
    } catch (e, stackTrace) {
      debugPrint('UPDATE CART ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CART - REMOVE ITEM
  // ============================================================

  static Future<void> removeFromCart({
    required String email,
    required int foodId,
  }) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/cart',
      queryParameters: {
        'email': email,
        'foodId': foodId.toString(),
      },
    );

    debugPrint('========================================');
    debugPrint('REMOVE FROM CART');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('FOOD ID: $foodId');
    debugPrint('========================================');

    try {
      final response = await http
          .delete(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'REMOVE CART STATUS: ${response.statusCode}',
      );

      debugPrint(
        'REMOVE CART BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to remove cart item: HTTP 502. '
          'The backend behind Cloudflare is not returning '
          'a valid response.',
        );
      }

      if (response.statusCode != 204 &&
          response.statusCode != 200) {
        throw Exception(
          'Failed to remove cart item: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e, stackTrace) {
      debugPrint('REMOVE CART ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CART - CLEAR
  // ============================================================

  static Future<void> clearCart(
    String email,
  ) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/cart/clear',
      queryParameters: {
        'email': email,
      },
    );

    debugPrint('========================================');
    debugPrint('CLEAR CART');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('========================================');

    try {
      final response = await http
          .delete(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'CLEAR CART STATUS: ${response.statusCode}',
      );

      debugPrint(
        'CLEAR CART BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to clear cart: HTTP 502. '
          'The backend behind Cloudflare is not returning '
          'a valid response.',
        );
      }

      if (response.statusCode != 204 &&
          response.statusCode != 200) {
        throw Exception(
          'Failed to clear cart: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e, stackTrace) {
      debugPrint('CLEAR CART ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // ORDERS - CHECKOUT
  // ============================================================

  static Future<Map<String, dynamic>> checkout(
    String email,
  ) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/orders/checkout',
      queryParameters: {
        'email': email,
      },
    );

    debugPrint('========================================');
    debugPrint('CHECKOUT');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('========================================');

    try {
      final response = await http
          .post(
            url,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'CHECKOUT STATUS: ${response.statusCode}',
      );

      debugPrint(
        'CHECKOUT BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Checkout failed with HTTP 502. '
          'The Cloudflare tunnel reached the backend '
          'but the backend returned an invalid response.',
        );
      }

      if (response.statusCode != 200 &&
          response.statusCode != 201) {
        throw Exception(
          'Checkout failed: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      if (response.body.trim().isEmpty) {
        throw Exception(
          'Checkout succeeded but backend returned an empty response',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception(
          'Invalid checkout response: expected JSON object',
        );
      }

      debugPrint(
        'CHECKOUT SUCCESS: orderId=${decoded['id']}',
      );

      return decoded;
    } catch (e, stackTrace) {
      debugPrint('CHECKOUT ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // ORDERS - GET USER ORDERS
  // ============================================================

  static Future<List<Map<String, dynamic>>> getOrders(
    String email,
  ) async {
    final url = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(
      path: '/api/orders',
      queryParameters: {
        'email': email,
      },
    );

    debugPrint('========================================');
    debugPrint('GET ORDERS');
    debugPrint('URL: $url');
    debugPrint('EMAIL: $email');
    debugPrint('========================================');

    try {
      final response = await http
          .get(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'GET ORDERS STATUS: ${response.statusCode}',
      );

      debugPrint(
        'GET ORDERS BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to load orders: HTTP 502. '
          'The backend behind Cloudflare is not returning '
          'a valid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load orders: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw Exception(
          'Invalid orders response: expected JSON array',
        );
      }

      return decoded.map<Map<String, dynamic>>((item) {
        if (item is! Map<String, dynamic>) {
          throw Exception(
            'Invalid order item: expected JSON object',
          );
        }

        return item;
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('GET ORDERS ERROR');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // ADMIN - GET ALL ORDERS
  // ============================================================

  static Future<List<Map<String, dynamic>>> getAdminOrders() async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/orders',
    );

    debugPrint('========================================');
    debugPrint('ADMIN GET ALL ORDERS');
    debugPrint('URL: $url');
    debugPrint('========================================');

    try {
      final response = await http
          .get(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'ADMIN ORDERS STATUS: ${response.statusCode}',
      );

      debugPrint(
        'ADMIN ORDERS BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to load admin orders: HTTP 502. '
          'The backend behind Cloudflare is not returning '
          'a valid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load admin orders: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw Exception(
          'Invalid admin orders response: expected JSON array',
        );
      }

      return decoded.map<Map<String, dynamic>>((item) {
        if (item is! Map<String, dynamic>) {
          throw Exception(
            'Invalid admin order: expected JSON object',
          );
        }

        return item;
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('========================================');
      debugPrint('ADMIN ORDERS ERROR');
      debugPrint('ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');
      debugPrint('========================================');

      rethrow;
    }
  }

  // ============================================================
  // TAB 2
  // ============================================================

  static Future<ApiResponse> getTab2() async {
    return _get(ApiConfig.tab2Url);
  }

  // ============================================================
  // TAB 3
  // ============================================================

  static Future<ApiResponse> getTab3() async {
    return _get(ApiConfig.tab3Url);
  }

  // ============================================================
  // COMMON GET
  // ============================================================

  static Future<ApiResponse> _get(
    String url,
  ) async {
    final uri = Uri.parse(url);

    debugPrint('========================================');
    debugPrint('GET REQUEST');
    debugPrint('URL: $uri');
    debugPrint('========================================');

    try {
      final response = await http
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'GET STATUS: ${response.statusCode}',
      );

      debugPrint(
        'GET BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'HTTP 502: Cloudflare reached the tunnel, '
          'but the backend server returned an invalid response.',
        );
      }

      if (response.statusCode == 503) {
        throw Exception(
          'HTTP 503: Backend service is unavailable.',
        );
      }

      if (response.statusCode == 504) {
        throw Exception(
          'HTTP 504: Backend server timed out.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Request failed: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        throw Exception(
          'Invalid API response: expected JSON object',
        );
      }

      return ApiResponse.fromJson(data);
    } catch (e, stackTrace) {
      debugPrint('GET ERROR: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // SPLASH SCREEN
  // ============================================================

  static Future<SplashConfig> getSplash() async {
    final url = Uri.parse(
      ApiConfig.splashUrl,
    );

    debugPrint('========================================');
    debugPrint('GET SPLASH');
    debugPrint('URL: $url');
    debugPrint('========================================');

    try {
      final response = await http
          .get(
            url,
            headers: const {
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        'GET SPLASH STATUS: ${response.statusCode}',
      );

      debugPrint(
        'GET SPLASH BODY: ${response.body}',
      );

      if (response.statusCode == 502) {
        throw Exception(
          'Failed to load splash: HTTP 502. '
          'Cloudflare reached the tunnel, but the backend '
          'returned an invalid response.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load splash: '
          'HTTP ${response.statusCode}: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception(
          'Invalid splash response: expected JSON object',
        );
      }

      return SplashConfig.fromJson(decoded);
    } catch (e, stackTrace) {
      debugPrint('GET SPLASH ERROR');
      debugPrint('ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // JSON DECODER
  // ============================================================

  static Map<String, dynamic>? _decodeJson(
    String body,
  ) {
    if (body.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return null;
    } catch (_) {
      return null;
    }
  }
}
