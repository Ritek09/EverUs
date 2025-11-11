import 'package:flutter/material.dart';
import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
// import 'package:agora_rtc_engine/agora_rtc_engine.dart'; // Commented out for now
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // This file was just generated

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize API service with demo token
  APIService.setAuthToken('demo_auth_token_${DateTime.now().millisecondsSinceEpoch}');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EverUs',
      theme: ThemeData(
        primarySwatch: Colors.red,
      ),
      home: const SplashScreen(),
    );
  }
}

// ----------------- ENHANCED API SERVICE MANAGER -----------------
class APIService {
  static const String baseUrl = 'https://api.everus.com';
  static const String wsUrl = 'wss://ws.everus.com';
  static String? _authToken;
  static dynamic _channel; // Changed from WebSocketChannel to dynamic

  static void setAuthToken(String token) {
    _authToken = token;
    _initializeWebSocket();
  }

  static void _initializeWebSocket() {
    try {
      // _channel = WebSocketChannel.connect(Uri.parse('$wsUrl?token=$_authToken'));
      _channel = null; // WebSocket commented out
    } catch (e) {
      print('WebSocket connection failed: $e');
    }
  }

  static Stream<dynamic> get realTimeUpdates {
    return _channel?.stream ?? const Stream.empty();
  }

  static Future<void> sendMessage(dynamic message) async {
    if (_channel != null) {
      // _channel!.sink.add(jsonEncode(message));
    }
  }

  static Future<Map<String, dynamic>> _makeRequest(
      String endpoint,
      Map<String, dynamic>? data, {
        String method = 'POST',
        bool requiresAuth = true
      }) async {
    try {
      final headers = {
        'Content-Type': 'application/json',
        if (requiresAuth && _authToken != null) 'Authorization': 'Bearer $_authToken'
      };

      final response = method == 'POST'
          ? await http.post(
        Uri.parse('$baseUrl/$endpoint'),
        headers: headers,
        body: jsonEncode(data),
      )
          : await http.get(
        Uri.parse('$baseUrl/$endpoint'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('API request failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('API request failed: $e');
    }
  }

  static Future<Map<String, dynamic>> get(String endpoint, {bool requiresAuth = true}) async {
    return await _makeRequest(endpoint, null, method: 'GET', requiresAuth: requiresAuth);
  }

  static Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> data, {bool requiresAuth = true}) async {
    return await _makeRequest(endpoint, data, method: 'POST', requiresAuth: requiresAuth);
  }

  static void dispose() {
    _channel?.sink.close();
  }
}

// ----------------- ENHANCED WEATHER & ROUTE PLANNER -----------------
class WeatherDatePlanner {
  static const String openWeatherApiKey = 'your_openweather_api_key';
  static const String eventbriteApiKey = 'your_eventbrite_api_key';
  static const String googleMapsApiKey = 'your_google_maps_api_key';

  static Future<Map<String, dynamic>> getWeatherSuggestions(String location) async {
    try {
      final response = await APIService.post('weather/suggestions', {
        'location': location,
        'units': 'metric'
      });
      return response;
    } catch (e) {
      final weatherConditions = ['sunny', 'rainy', 'cloudy', 'snowy'];
      final randomCondition = weatherConditions[Random().nextInt(weatherConditions.length)];

      Map<String, List<String>> suggestions = {
        'sunny': ['Beach picnic', 'Outdoor hiking', 'Rooftop bar', 'Park date'],
        'rainy': ['Museum visit', 'Coffee shop', 'Indoor cooking class', 'Movie night'],
        'cloudy': ['Art gallery', 'Bookstore browsing', 'Wine tasting', 'Mini golf'],
        'snowy': ['Ice skating', 'Hot chocolate cafe', 'Ski resort', 'Cozy fireplace dinner']
      };

      return {
        'condition': randomCondition,
        'temperature': '${Random().nextInt(30) + 10}°C',
        'suggestions': suggestions[randomCondition] ?? [],
        'location': location,
        'icon': _getWeatherIcon(randomCondition)
      };
    }
  }

  static String _getWeatherIcon(String condition) {
    switch (condition) {
      case 'sunny': return '☀️';
      case 'rainy': return '🌧️';
      case 'cloudy': return '☁️';
      case 'snowy': return '❄️';
      default: return '🌈';
    }
  }

  static Future<Map<String, dynamic>> getOptimalRoute({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
    String mode = 'driving'
  }) async {
    try {
      final response = await APIService.post('routes/calculate', {
        'start': {'lat': startLat, 'lng': startLng},
        'end': {'lat': endLat, 'lng': endLng},
        'mode': mode,
        'alternatives': true
      });
      return response;
    } catch (e) {
      final distance = _calculateDistance(startLat, startLng, endLat, endLng);
      final duration = (distance / 50 * 60).round();

      return {
        'distance': {'text': '${distance.toStringAsFixed(1)} km', 'value': distance * 1000},
        'duration': {'text': '${duration} mins', 'value': duration * 60},
        'polyline': '',
        'steps': [
          {
            'instruction': 'Start at your location',
            'distance': {'text': '0 km', 'value': 0},
            'duration': {'text': '0 mins', 'value': 0}
          },
          {
            'instruction': 'Arrive at destination',
            'distance': {'text': '${distance.toStringAsFixed(1)} km', 'value': distance * 1000},
            'duration': {'text': '${duration} mins', 'value': duration * 60}
          }
        ],
        'bounds': {
          'northeast': {'lat': max(startLat, endLat) + 0.01, 'lng': max(startLng, endLng) + 0.01},
          'southwest': {'lat': min(startLat, endLat) - 0.01, 'lng': min(startLng, endLng) - 0.01}
        }
      };
    }
  }

  static double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
            sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  static double _toRadians(double degree) {
    return degree * pi / 180;
  }

  static Future<List<Map<String, dynamic>>> getLocalEvents(String location) async {
    try {
      final response = await APIService.post('events/nearby', {
        'location': location,
        'radius': 20,
        'categories': ['music', 'food', 'art', 'sports']
      });
      return List<Map<String, dynamic>>.from(response['events'] ?? []);
    } catch (e) {
      return [
        {
          'name': 'Live Jazz Night',
          'venue': 'Downtown Club',
          'date': 'Tomorrow, 8:00 PM',
          'price': '\$25',
          'type': 'Music',
          'distance': '1.2 km',
          'rating': 4.5
        }
      ];
    }
  }

  static Future<Map<String, dynamic>> getTrafficConditions(double lat, double lng) async {
    try {
      final response = await APIService.post('traffic/conditions', {
        'location': {'lat': lat, 'lng': lng},
        'radius': 10
      });
      return response;
    } catch (e) {
      return {
        'level': Random().nextInt(4) + 1,
        'description': ['Light', 'Moderate', 'Heavy', 'Very Heavy'][Random().nextInt(4)],
        'updateTime': DateTime.now().toIso8601String()
      };
    }
  }
}

// ----------------- ENHANCED LOCATION SERVICE WITH ROUTE PLANNING -----------------
class LocationService {
  static Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions denied');
        }
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high
      );

      return {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'address': 'Current Location',
        'timestamp': position.timestamp?.toIso8601String(),
        'accuracy': position.accuracy
      };
    } catch (e) {
      return {
        'latitude': 40.7128,
        'longitude': -74.0060,
        'address': 'New York, NY',
        'timestamp': DateTime.now().toIso8601String(),
        'accuracy': 0.0
      };
    }
  }

  static Future<List<Map<String, dynamic>>> getNearbyUsers() async {
    try {
      final location = await getCurrentLocation();
      final response = await APIService.post('users/nearby', {
        'latitude': location['latitude'],
        'longitude': location['longitude'],
        'radius': 10,
        'limit': 20
      });
      return List<Map<String, dynamic>>.from(response['users'] ?? []);
    } catch (e) {
      return [
        {
          'id': '1',
          'name': 'Alex',
          'distance': '0.5 km',
          'interests': ['Music', 'Travel', 'Food'],
          'image': 'assets/images/A1.png',
          'compatibility': 85,
          'isOnline': true
        }
      ];
    }
  }

  static Future<List<Map<String, dynamic>>> getDateSpotsNearby() async {
    try {
      final location = await getCurrentLocation();
      final response = await APIService.post('places/nearby', {
        'latitude': location['latitude'],
        'longitude': location['longitude'],
        'radius': 5,
        'types': ['restaurant', 'cafe', 'park', 'museum', 'bar'],
        'limit': 15
      });
      return List<Map<String, dynamic>>.from(response['places'] ?? []);
    } catch (e) {
      return [
        {
          'name': 'Sunset Restaurant',
          'type': 'Fine Dining',
          'distance': '0.8 km',
          'rating': 4.5,
          'price': '\$\$',
          'latitude': 40.7138,
          'longitude': -74.0070
        }
      ];
    }
  }

  static Future<void> launchMapsNavigation(double startLat, double startLng, double endLat, double endLng) async {
    final url = 'https://www.google.com/maps/dir/?api=1&origin=$startLat,$startLng&destination=$endLat,$endLng&travelmode=driving';

    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else {
      throw 'Could not launch maps';
    }
  }
}

// ----------------- ENHANCED REAL-TIME CHAT & NOTIFICATIONS -----------------
class ChatService {
  static final Map<String, dynamic> _chatChannels = {};

  static Stream<Map<String, dynamic>> getMessages(String chatId) {
    if (!_chatChannels.containsKey(chatId)) {
      // _chatChannels[chatId] = WebSocketChannel.connect(
      //     Uri.parse('wss://chat.everus.com/$chatId?token=${APIService._authToken}')
      // );
    }

    return _chatChannels[chatId]?.stream.map((data) {
      return jsonDecode(data) as Map<String, dynamic>;
    }) ?? const Stream.empty();
  }

  static Future<void> sendMessage(String chatId, String message) async {
    if (_chatChannels.containsKey(chatId)) {
      // _chatChannels[chatId]!.sink.add(jsonEncode({
      //   'type': 'message',
      //   'content': message,
      //   'timestamp': DateTime.now().toIso8601String(),
      //   'sender': 'current_user'
      // }));
    }
  }

  static Future<void> sendPushNotification(String token, String message, Map<String, dynamic>? data) async {
    try {
      await APIService.post('notifications/send', {
        'token': token,
        'message': message,
        'data': data,
        'priority': 'high'
      });
    } catch (e) {
      print('Push notification failed: $e');
    }
  }

  static void disposeChat(String chatId) {
    _chatChannels[chatId]?.sink.close();
    _chatChannels.remove(chatId);
  }
}

// ----------------- ENHANCED AI-POWERED FEATURES -----------------
class AIService {
  static Future<Map<String, dynamic>> getCompatibilityAnalysis(String user1Id, String user2Id) async {
    try {
      final response = await APIService.post('ai/compatibility', {
        'user1': user1Id,
        'user2': user2Id,
        'includeInsights': true,
        'includeRecommendations': true
      });
      return response;
    } catch (e) {
      return {
        'compatibilityScore': Random().nextInt(30) + 70,
        'strengths': ['Communication', 'Shared Values', 'Sense of Humor'],
        'growthAreas': ['Conflict Resolution', 'Personal Space'],
        'insights': 'Great potential for long-term connection!',
        'recommendations': [
          'Try new activities together',
          'Schedule regular check-ins',
          'Explore shared hobbies'
        ],
        'personalityMatch': {
          'communication': Random().nextInt(40) + 60,
          'values': Random().nextInt(40) + 60,
          'lifestyle': Random().nextInt(40) + 60
        }
      };
    }
  }

  static Future<List<String>> getConversationStarters() async {
    try {
      final response = await APIService.get('ai/conversation-starters');
      return List<String>.from(response['starters'] ?? []);
    } catch (e) {
      return [
        "What's your idea of a perfect day?",
        "If you could travel anywhere tomorrow, where would you go?",
        "What's something you're passionate about?",
        "What's the best compliment you've ever received?",
        "What's your favorite way to relax after a long day?"
      ];
    }
  }

  static Future<Map<String, dynamic>> analyzeRelationshipTrends(String relationshipId) async {
    try {
      final response = await APIService.post('ai/relationship-trends', {
        'relationshipId': relationshipId,
        'timeRange': '30d'
      });
      return response;
    } catch (e) {
      return {
        'communicationFrequency': 'High',
        'moodCorrelation': 'Positive',
        'activityDiversity': 'Moderate',
        'growthTrend': 'Improving',
        'insights': 'Strong emotional connection developing',
        'suggestions': [
          'Try more adventurous dates',
          'Schedule weekly quality time',
          'Explore new shared interests'
        ],
        'metrics': {
          'engagement': Random().nextInt(40) + 60,
          'satisfaction': Random().nextInt(40) + 60,
          'growth': Random().nextInt(40) + 60
        }
      };
    }
  }

  static Future<Map<String, dynamic>> generateDateIdeas({
    required String location,
    required List<String> interests,
    required String budget,
    String? weatherCondition
  }) async {
    try {
      final response = await APIService.post('ai/date-ideas', {
        'location': location,
        'interests': interests,
        'budget': budget,
        'weatherCondition': weatherCondition,
        'count': 5
      });
      return response;
    } catch (e) {
      return {
        'ideas': [
          {
            'title': 'Sunset Picnic',
            'description': 'Romantic picnic with local delicacies',
            'budget': '\$',
            'duration': '2-3 hours',
            'locationType': 'Outdoor'
          }
        ]
      };
    }
  }
}

// ----------------- ENHANCED PAYMENT & GIFT INTEGRATION -----------------
class PaymentService {
  static Future<Map<String, dynamic>> purchasePremiumSubscription(String planId) async {
    try {
      final response = await APIService.post('payments/subscribe', {
        'planId': planId,
        'paymentMethod': 'card',
        'autoRenew': true
      });
      return response;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<List<Map<String, dynamic>>> getGiftRecommendations({
    required String recipientId,
    required String occasion,
    required String budget
  }) async {
    try {
      final response = await APIService.post('gifts/recommendations', {
        'recipientId': recipientId,
        'occasion': occasion,
        'budget': budget,
        'limit': 10
      });
      return List<Map<String, dynamic>>.from(response['gifts'] ?? []);
    } catch (e) {
      return [
        {
          'name': 'Personalized Jewelry',
          'price': '\$89.99',
          'category': 'Romantic',
          'deliveryTime': '2-3 days',
          'image': 'assets/images/gift1.jpg',
          'rating': 4.8,
          'vendor': 'Artisan Jewelers'
        }
      ];
    }
  }

  static Future<Map<String, dynamic>> sendRealGift(Map<String, dynamic> gift, String recipientId) async {
    try {
      final response = await APIService.post('gifts/send', {
        'gift': gift,
        'recipientId': recipientId,
        'message': 'Thinking of you!',
        'wrapGift': true
      });
      return response;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}

// ----------------- ENHANCED CLOUD SYNC & BACKUP -----------------
class CloudSyncService {
  static Future<Map<String, dynamic>> backupUserData() async {
    try {
      final response = await APIService.post('backup/create', {
        'include': ['memories', 'messages', 'preferences', 'matches'],
        'encrypt': true
      });
      return response;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> syncAcrossDevices() async {
    try {
      final response = await APIService.post('sync/now', {
        'devices': ['current'],
        'force': true
      });
      return response;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getInsights(String timeframe) async {
    try {
      final response = await APIService.post('analytics/insights', {
        'timeframe': timeframe,
        'metrics': ['engagement', 'growth', 'communication']
      });
      return response;
    } catch (e) {
      return {
        'memoriesCount': 24,
        'messagesExchanged': 156,
        'datesPlanned': 8,
        'moodAverage': 'Positive',
        'weeklyActivity': 'Active',
        'recommendations': [
          'Try more outdoor activities',
          'Schedule regular date nights',
          'Explore new conversation topics'
        ],
        'trends': {
          'communication': '+12%',
          'engagement': '+8%',
          'satisfaction': '+15%'
        }
      };
    }
  }
}

// ----------------- ENHANCED VIDEO CALL INTEGRATION -----------------
class VideoCallService {
  // static final AgoraRtcEngine _engine = AgoraRtcEngine.create('your_agora_app_id');

  static Future<String> createVideoRoom() async {
    try {
      final response = await APIService.post('video/room/create', {
        'type': 'date',
        'participants': 2,
        'features': ['chat', 'recording']
      });
      return response['roomId'];
    } catch (e) {
      return 'room_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  static Future<Map<String, dynamic>> startVideoCall(String matchId) async {
    try {
      final response = await APIService.post('video/call/start', {
        'matchId': matchId,
        'type': 'video',
        'duration': 30
      });
      return response;
    } catch (e) {
      return {
        'success': true,
        'roomId': 'room_${DateTime.now().millisecondsSinceEpoch}',
        'token': 'demo_token'
      };
    }
  }

  static Future<void> initializeAgora() async {
    // await _engine.initialize(const RtcEngineContext(
    //   appId: 'your_agora_app_id',
    // ));
    // await _engine.enableVideo();
  }

  static Future<void> endCall(String roomId) async {
    await APIService.post('video/call/end', {'roomId': roomId});
    // await _engine.leaveChannel();
  }
}

// ----------------- ENHANCED PERSONALITY & COMPATIBILITY APIs -----------------
class PersonalityService {
  static Future<Map<String, dynamic>> getPersonalityAssessment(String userId) async {
    try {
      final response = await APIService.post('personality/assessment', {
        'userId': userId,
        'type': 'comprehensive'
      });
      return response;
    } catch (e) {
      return {
        'personalityType': 'The Adventurer',
        'traits': ['Spontaneous', 'Creative', 'Energetic', 'Adaptable'],
        'communicationStyle': 'Direct and Expressive',
        'loveLanguage': 'Quality Time & Physical Touch',
        'compatibilityWith': ['The Planner', 'The Thinker'],
        'growthAreas': ['Patience', 'Long-term Planning'],
        'scores': {
          'openness': Random().nextInt(40) + 60,
          'conscientiousness': Random().nextInt(40) + 60,
          'extraversion': Random().nextInt(40) + 60,
          'agreeableness': Random().nextInt(40) + 60,
          'neuroticism': Random().nextInt(40) + 60
        }
      };
    }
  }

  static Future<double> calculateCompatibilityScore(String user1Id, String user2Id) async {
    try {
      final response = await APIService.post('compatibility/calculate', {
        'user1': user1Id,
        'user2': user2Id
      });
      return (response['score'] ?? 0.85).toDouble();
    } catch (e) {
      return (Random().nextInt(30) + 70) / 100.0;
    }
  }

  static Future<List<Map<String, dynamic>>> getCompatibleMatches() async {
    try {
      final response = await APIService.get('matches/compatible');
      return List<Map<String, dynamic>>.from(response['matches'] ?? []);
    } catch (e) {
      return [];
    }
  }
}

// ----------------- ENHANCED SAFETY & VERIFICATION -----------------
class SafetyService {
  static Future<Map<String, dynamic>> verifyProfile(String userId) async {
    try {
      final response = await APIService.post('safety/verify', {
        'userId': userId,
        'type': 'comprehensive'
      });
      return response;
    } catch (e) {
      return {
        'verified': true,
        'level': 'high',
        'badges': ['ID Verified', 'Phone Verified'],
        'verifiedAt': DateTime.now().toIso8601String()
      };
    }
  }

  static Future<Map<String, dynamic>> reportUser(String userId, String reason, String details) async {
    try {
      final response = await APIService.post('safety/report', {
        'reportedUserId': userId,
        'reason': reason,
        'details': details,
        'evidence': []
      });
      return response;
    } catch (e) {
      return {'success': true, 'caseId': 'case_${DateTime.now().millisecondsSinceEpoch}'};
    }
  }

  static Future<List<Map<String, dynamic>>> getSafetyResources() async {
    try {
      final response = await APIService.get('safety/resources');
      return List<Map<String, dynamic>>.from(response['resources'] ?? []);
    } catch (e) {
      return [
        {
          'title': 'Online Dating Safety Tips',
          'type': 'Guide',
          'url': 'https://safety.everus.com/guide',
          'category': 'Education'
        }
      ];
    }
  }

  static Future<void> activateEmergencyProtocol() async {
    try {
      await APIService.post('safety/emergency', {
        'location': await LocationService.getCurrentLocation(),
        'timestamp': DateTime.now().toIso8601String()
      });
    } catch (e) {
      print('Emergency protocol failed: $e');
    }
  }
}

// ----------------- ENHANCED REAL-TIME FEATURES -----------------
class RealTimeService {
  static final dynamic _realtimeChannel = null; // WebSocket commented out

  static Stream<Map<String, dynamic>> get typingNotifications {
    return _realtimeChannel?.stream.where((data) {
      final json = jsonDecode(data);
      return json['type'] == 'typing';
    }).map((data) => jsonDecode(data) as Map<String, dynamic>) ?? const Stream.empty();
  }

  static Stream<Map<String, dynamic>> get onlineStatus {
    return _realtimeChannel?.stream.where((data) {
      final json = jsonDecode(data);
      return json['type'] == 'presence';
    }).map((data) => jsonDecode(data) as Map<String, dynamic>) ?? const Stream.empty();
  }

  static Stream<Map<String, dynamic>> get locationUpdates {
    return _realtimeChannel?.stream.where((data) {
      final json = jsonDecode(data);
      return json['type'] == 'location';
    }).map((data) => jsonDecode(data) as Map<String, dynamic>) ?? const Stream.empty();
  }

  static Stream<Map<String, dynamic>> get matchUpdates {
    return _realtimeChannel?.stream.where((data) {
      final json = jsonDecode(data);
      return json['type'] == 'match';
    }).map((data) => jsonDecode(data) as Map<String, dynamic>) ?? const Stream.empty();
  }

  static Future<void> sendTypingIndicator(String chatId, bool isTyping) async {
    // _realtimeChannel.sink.add(jsonEncode({
    //   'type': 'typing',
    //   'chatId': chatId,
    //   'isTyping': isTyping,
    //   'timestamp': DateTime.now().toIso8601String()
    // }));
  }

  static void dispose() {
    _realtimeChannel?.sink.close();
  }
}

// ----------------- ENHANCED SECURITY -----------------
class SecurityService {
  static Future<String> encryptData(String data) async {
    try {
      final response = await APIService.post('security/encrypt', {
        'data': data,
        'algorithm': 'aes-256-gcm'
      });
      return response['encryptedData'];
    } catch (e) {
      return 'encrypted_${base64Encode(utf8.encode(data))}';
    }
  }

  static Future<bool> validateSession() async {
    try {
      final response = await APIService.get('auth/validate');
      return response['valid'] == true;
    } catch (e) {
      return false;
    }
  }

  static Future<void> auditLog(String action, Map<String, dynamic>? metadata) async {
    try {
      await APIService.post('security/audit', {
        'action': action,
        'metadata': metadata,
        'timestamp': DateTime.now().toIso8601String(),
        'deviceInfo': {
          'platform': defaultTargetPlatform.toString(),
          'timestamp': DateTime.now().toIso8601String()
        }
      });
    } catch (e) {
      print('Audit log failed: $e');
    }
  }

  static Future<Map<String, dynamic>> getSecurityReport() async {
    try {
      final response = await APIService.get('security/report');
      return response;
    } catch (e) {
      return {
        'lastPasswordChange': DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
        'twoFactorEnabled': false,
        'suspiciousActivities': 0,
        'securityScore': 85
      };
    }
  }
}

// ----------------- ENHANCED DATA SERVICE WITH API INTEGRATION -----------------
class EnhancedDataService {
  static final EnhancedDataService _instance = EnhancedDataService._internal();
  factory EnhancedDataService() => _instance;
  EnhancedDataService._internal();

  List<Map<String, dynamic>> memories = [];
  List<Map<String, dynamic>> specialDates = [];
  List<Map<String, dynamic>> dailyNotes = [];
  List<Map<String, dynamic>> milestones = [];
  List<Map<String, dynamic>> journalEntries = [];
  List<Map<String, dynamic>> chatMessages = [];
  String currentMood = '';
  List<Map<String, dynamic>> moodHistory = [];
  List<Map<String, dynamic>> giftIdeas = [];
  List<Map<String, dynamic>> secretMemories = [];
  List<Map<String, dynamic>> gameScores = [];
  List<Map<String, dynamic>> events = [];
  Map<String, dynamic> userProfile = {
    'name': 'User',
    'email': 'user@example.com',
    'age': 25,
    'bio': 'Add your bio here',
    'interests': [],
    'photos': [],
  };
  List<Map<String, dynamic>> matches = [];
  List<Map<String, dynamic>> routes = [];

  void addMemory(Map<String, dynamic> memory) {
    memories.add({
      ...memory,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'likes': 0,
      'comments': [],
    });
  }

  void likeMemory(int index) {
    memories[index]['likes'] = (memories[index]['likes'] ?? 0) + 1;
  }

  void addComment(int index, String comment) {
    if (memories[index]['comments'] == null) {
      memories[index]['comments'] = [];
    }
    memories[index]['comments'].add({
      'text': comment,
      'timestamp': DateTime.now(),
    });
  }

  void addSpecialDate(Map<String, dynamic> date) {
    specialDates.add({
      ...date,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'reminderSent': false,
    });
  }

  void addDailyNote(Map<String, dynamic> note) {
    dailyNotes.add({
      ...note,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'reactions': [],
    });
  }

  void addReactionToNote(int index, String reaction) {
    if (dailyNotes[index]['reactions'] == null) {
      dailyNotes[index]['reactions'] = [];
    }
    dailyNotes[index]['reactions'].add(reaction);
  }

  void addMilestone(Map<String, dynamic> milestone) {
    milestones.add({
      ...milestone,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'progress': 0.0,
    });
  }

  void updateMilestoneProgress(int index, double progress) {
    milestones[index]['progress'] = progress;
  }

  void addJournalEntry(Map<String, dynamic> entry) {
    journalEntries.add({
      ...entry,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'category': entry['category'] ?? 'general',
    });
  }

  void addChatMessage(Map<String, dynamic> message) {
    chatMessages.add({
      ...message,
      'id': DateTime.now().millisecondsSinceEpoch,
      'timestamp': DateTime.now(),
      'read': false,
    });
  }

  void setMood(String mood, {int intensity = 5}) {
    currentMood = mood;
    moodHistory.add({
      'mood': mood,
      'intensity': intensity,
      'timestamp': DateTime.now(),
      'note': '',
    });
  }

  void addGiftIdea(Map<String, dynamic> idea) {
    giftIdeas.add({
      ...idea,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'priority': idea['priority'] ?? 'medium',
      'budget': idea['budget'] ?? 0,
    });
  }

  void addSecretMemory(Map<String, dynamic> memory) {
    secretMemories.add({
      ...memory,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'isLocked': true,
      'encrypted': true,
    });
  }

  void addGameScore(Map<String, dynamic> score) {
    gameScores.add({
      ...score,
      'id': DateTime.now().millisecondsSinceEpoch,
      'playedAt': DateTime.now(),
      'difficulty': score['difficulty'] ?? 'easy',
    });
  }

  void addEvent(Map<String, dynamic> event) {
    events.add({
      ...event,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'notifications': true,
      'guests': [],
    });
  }

  // NEW: Enhanced routes with navigation
  void addRoute(Map<String, dynamic> route) {
    routes.add({
      ...route,
      'id': DateTime.now().millisecondsSinceEpoch,
      'createdAt': DateTime.now(),
      'isFavorite': false,
    });
  }

  // Profile management
  void updateProfile(Map<String, dynamic> updates) {
    userProfile.addAll(updates);
  }

  void addProfilePhoto(String photoPath) {
    if (userProfile['photos'] == null) {
      userProfile['photos'] = [];
    }
    userProfile['photos'].add(photoPath);
  }

  // Matches management
  void addMatch(Map<String, dynamic> match) {
    matches.add({
      ...match,
      'id': DateTime.now().millisecondsSinceEpoch,
      'matchedAt': DateTime.now(),
    });
  }

  // NEW: API Integration Methods for Route Planning
  Future<Map<String, dynamic>> calculateOptimalRoute({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
    String mode = 'driving'
  }) async {
    try {
      final route = await WeatherDatePlanner.getOptimalRoute(
          startLat: startLat,
          startLng: startLng,
          endLat: endLat,
          endLng: endLng,
          mode: mode
      );

      addRoute({
        'start': {'lat': startLat, 'lng': startLng},
        'end': {'lat': endLat, 'lng': endLng},
        'route': route,
        'mode': mode
      });

      return route;
    } catch (e) {
      return {
        'error': 'Route calculation failed',
        'distance': {'text': 'Unknown', 'value': 0},
        'duration': {'text': 'Unknown', 'value': 0}
      };
    }
  }

  // NEW: Traffic conditions
  Future<Map<String, dynamic>> getTrafficConditions() async {
    try {
      final location = await LocationService.getCurrentLocation();
      return await WeatherDatePlanner.getTrafficConditions(
          location['latitude'] as double,
          location['longitude'] as double
      );
    } catch (e) {
      return {'level': 1, 'description': 'Light'};
    }
  }

  // NEW: Fetch nearby events with API
  Future<List<Map<String, dynamic>>> fetchNearbyEvents() async {
    try {
      final location = await LocationService.getCurrentLocation();
      return await WeatherDatePlanner.getLocalEvents(location['address'] as String);
    } catch (e) {
      return [];
    }
  }

  // ... [ALL OTHER EXISTING API METHODS REMAIN THE SAME] ...
  Future<void> syncWithCloud() async {
    try {
      await CloudSyncService.backupUserData();
      await CloudSyncService.syncAcrossDevices();
    } catch (e) {
      print('Cloud sync failed: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchRecommendedMatches() async {
    try {
      final nearbyUsers = await LocationService.getNearbyUsers();
      final List<Map<String, dynamic>> recommendedMatches = [];

      for (var user in nearbyUsers) {
        final compatibility = await PersonalityService.calculateCompatibilityScore(
            'current_user', user['id'] as String);

        if (compatibility > 0.7) {
          recommendedMatches.add({
            ...user,
            'compatibilityScore': (compatibility * 100).round()
          });
        }
      }

      return recommendedMatches;
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> fetchUserAnalytics() async {
    try {
      final insights = await CloudSyncService.getInsights('30d');
      final trends = await AIService.analyzeRelationshipTrends('current_relationship');

      return {
        ...insights,
        'trends': trends,
        'weeklyProgress': '+12%',
        'engagementScore': 'High'
      };
    } catch (e) {
      return {
        'weeklyProgress': '0%',
        'engagementScore': 'Moderate'
      };
    }
  }

  Future<Map<String, dynamic>> getAIDateSuggestions() async {
    try {
      final location = await LocationService.getCurrentLocation();
      final weather = await WeatherDatePlanner.getWeatherSuggestions(location['address'] as String);
      final spots = await LocationService.getDateSpotsNearby();

      return {
        'location': location,
        'weather': weather,
        'spots': spots,
        'aiRecommendation': 'Perfect day for outdoor activities!'
      };
    } catch (e) {
      return {
        'aiRecommendation': 'Try a cozy indoor date today!'
      };
    }
  }
}

// ----------------- NEW ROUTE PLANNING PAGE -----------------
class RoutePlanningPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const RoutePlanningPage({super.key, required this.dataService});

  @override
  State<RoutePlanningPage> createState() => _RoutePlanningPageState();
}

class _RoutePlanningPageState extends State<RoutePlanningPage> {
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();
  Map<String, dynamic>? _currentRoute;
  Map<String, dynamic>? _trafficConditions;
  bool _isLoading = false;
  String _selectedMode = 'driving';

  @override
  void initState() {
    super.initState();
    _loadCurrentLocation();
    _loadTrafficConditions();
  }

  Future<void> _loadCurrentLocation() async {
    final location = await LocationService.getCurrentLocation();
    setState(() {
      _startController.text = location['address'] as String;
    });
  }

  Future<void> _loadTrafficConditions() async {
    final conditions = await widget.dataService.getTrafficConditions();
    setState(() {
      _trafficConditions = conditions;
    });
  }

  Future<void> _calculateRoute() async {
    if (_startController.text.isEmpty || _endController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter start and end locations')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // For demo purposes, using fixed coordinates
      // In real app, you would geocode the addresses
      final startLocation = await LocationService.getCurrentLocation();
      final endLocation = {
        'latitude': (startLocation['latitude'] as double) + 0.01,
        'longitude': (startLocation['longitude'] as double) + 0.01,
      };

      final route = await widget.dataService.calculateOptimalRoute(
          startLat: startLocation['latitude'] as double,
          startLng: startLocation['longitude'] as double,
          endLat: endLocation['latitude'] as double,
          endLng: endLocation['longitude'] as double,
          mode: _selectedMode
      );

      setState(() {
        _currentRoute = route;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Route calculation failed: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _launchNavigation() async {
    if (_currentRoute != null) {
      final startLocation = await LocationService.getCurrentLocation();
      final endLocation = {
        'latitude': (startLocation['latitude'] as double) + 0.01,
        'longitude': (startLocation['longitude'] as double) + 0.01,
      };

      await LocationService.launchMapsNavigation(
        startLocation['latitude'] as double,
        startLocation['longitude'] as double,
        endLocation['latitude'] as double,
        endLocation['longitude'] as double,
      );
    }
  }

  Widget _buildTrafficIndicator() {
    if (_trafficConditions == null) return const SizedBox();

    final level = _trafficConditions!['level'] ?? 1;
    final description = _trafficConditions!['description'] ?? 'Light';

    Color color;
    switch (level) {
      case 1: color = Colors.green; break;
      case 2: color = Colors.yellow; break;
      case 3: color = Colors.orange; break;
      case 4: color = Colors.red; break;
      default: color = Colors.green;
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.traffic, color: color),
            const SizedBox(width: 8),
            Text('Traffic: $description', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteInfo() {
    if (_currentRoute == null) return const SizedBox();

    final distance = _currentRoute!['distance']?['text'] ?? 'Unknown';
    final duration = _currentRoute!['duration']?['text'] ?? 'Unknown';

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Route Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.place, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(child: Text(_startController.text)),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: VerticalDivider(),
            ),
            Row(
              children: [
                const Icon(Icons.flag, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(child: Text(_endController.text)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetric('Distance', distance, Icons.arrow_right_alt),
                _buildMetric('Duration', duration, Icons.access_time),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _launchNavigation,
                icon: const Icon(Icons.navigation),
                label: const Text('Start Navigation'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.pinkAccent),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Route Planning',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Traffic Conditions
            _buildTrafficIndicator(),

            const SizedBox(height: 20),

            // Route Input Form
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Plan Your Route', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _startController,
                      decoration: const InputDecoration(
                        labelText: 'Start Location',
                        prefixIcon: Icon(Icons.place, color: Colors.green),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _endController,
                      decoration: const InputDecoration(
                        labelText: 'Destination',
                        prefixIcon: Icon(Icons.flag, color: Colors.red),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedMode,
                      decoration: const InputDecoration(
                        labelText: 'Travel Mode',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(value: 'driving', child: Row(
                          children: [const Icon(Icons.directions_car), const SizedBox(width: 8), const Text('Driving')],
                        )),
                        DropdownMenuItem(value: 'walking', child: Row(
                          children: [const Icon(Icons.directions_walk), const SizedBox(width: 8), const Text('Walking')],
                        )),
                        DropdownMenuItem(value: 'transit', child: Row(
                          children: [const Icon(Icons.directions_transit), const SizedBox(width: 8), const Text('Transit')],
                        )),
                      ],
                      onChanged: (value) => setState(() => _selectedMode = value!),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _calculateRoute,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pinkAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isLoading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator())
                            : const Text('Calculate Route', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Route Results
            if (_currentRoute != null) _buildRouteInfo(),

            // Recent Routes
            if (widget.dataService.routes.isNotEmpty) ...[
              const SizedBox(height: 20),
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Recent Routes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...widget.dataService.routes.reversed.take(3).map((route) => ListTile(
                        leading: const Icon(Icons.history, color: Colors.pinkAccent),
                        title: Text('${route['start']['lat'].toStringAsFixed(4)}, ${route['start']['lng'].toStringAsFixed(4)} → ${route['end']['lat'].toStringAsFixed(4)}, ${route['end']['lng'].toStringAsFixed(4)}'),
                        subtitle: Text('${route['route']['distance']['text']} • ${route['route']['duration']['text']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.navigation),
                          onPressed: () {
                            LocationService.launchMapsNavigation(
                              route['start']['lat'] as double,
                              route['start']['lng'] as double,
                              route['end']['lat'] as double,
                              route['end']['lng'] as double,
                            );
                          },
                        ),
                      )).toList(),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ----------------- ENHANCED HOME HUB WITH NEW FEATURES -----------------
class HomeHub extends StatelessWidget {
  final String name;
  final EnhancedDataService dataService;
  const HomeHub({super.key, required this.name, required this.dataService});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> features = [
      {
        "icon": Icons.photo_library,
        "title": "Shared Memories",
        "desc": "Photos with likes & comments",
        "page": SharedMemoriesPage(dataService: dataService)
      },
      {
        "icon": Icons.calendar_today,
        "title": "Special Dates",
        "desc": "Anniversaries with countdowns",
        "page": SpecialDatesPage(dataService: dataService)
      },
      {
        "icon": Icons.note,
        "title": "Daily Notes",
        "desc": "Notes with reactions",
        "page": DailyNotesPage(dataService: dataService)
      },
      {
        "icon": Icons.timeline,
        "title": "Connection Tracker",
        "desc": "Milestones with progress",
        "page": ConnectionTrackerPage(dataService: dataService)
      },
      {
        "icon": Icons.mood,
        "title": "Mood Sync",
        "desc": "Share feelings with intensity",
        "page": MoodSyncPage(dataService: dataService)
      },
      {
        "icon": Icons.card_giftcard,
        "title": "Gift Ideas",
        "desc": "Plan surprises & wishlist",
        "page": GiftIdeasPage(dataService: dataService)
      },
      {
        "icon": Icons.lock,
        "title": "Secret Album",
        "desc": "Private encrypted memories",
        "page": SecretAlbumPage(dataService: dataService)
      },
      {
        "icon": Icons.videogame_asset,
        "title": "Mini Games",
        "desc": "Love quizzes & trivia",
        "page": MiniGamesPage(dataService: dataService)
      },
      {
        "icon": Icons.event,
        "title": "Event Planner",
        "desc": "Plan dates & anniversaries",
        "page": EventPlannerPage(dataService: dataService)
      },
      // NEW API-ENHANCED FEATURES
      {
        "icon": Icons.auto_awesome,
        "title": "AI Compatibility",
        "desc": "Smart relationship insights",
        "page": AICompatibilityPage(dataService: dataService)
      },
      {
        "icon": Icons.assignment,
        "title": "Date Planning",
        "desc": "Weather-based date ideas",
        "page": DatePlanningPage(dataService: dataService)
      },
      {
        "icon": Icons.analytics,
        "title": "Analytics",
        "desc": "Relationship statistics",
        "page": AnalyticsPage(dataService: dataService)
      },
      {
        "icon": Icons.workspace_premium,
        "title": "Premium",
        "desc": "Unlock advanced features",
        "page": PremiumPage(dataService: dataService)
      },
      // NEW ROUTE PLANNING FEATURE
      {
        "icon": Icons.route,
        "title": "Route Planning",
        "desc": "Best routes for dates",
        "page": RoutePlanningPage(dataService: dataService)
      },
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text("Welcome $name 👋",
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 10),
            const Text("Here's your shared space",
                style: TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.1,
                ),
                itemCount: features.length,
                itemBuilder: (c, i) {
                  final feature = features[i];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => feature["page"] as Widget),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.9),
                            Colors.pink.shade50,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 6,
                            offset: const Offset(2, 2),
                          )
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(feature["icon"] as IconData, size: 40, color: Colors.red.shade400),
                          const SizedBox(height: 12),
                          Text(
                            feature["title"] as String,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, color: Colors.red.shade700),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            feature["desc"] as String,
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- ENHANCED IMAGE SERVICE -----------------
class ImageService {
  static final ImagePicker _picker = ImagePicker();

  static Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      return image;
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }

  static Future<XFile?> takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      return photo;
    } catch (e) {
      print('Error taking photo: $e');
      return null;
    }
  }

  static Future<List<XFile?>> pickMultipleImages() async {
    try {
      final List<XFile?> images = await _picker.pickMultiImage(
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      return images;
    } catch (e) {
      print('Error picking multiple images: $e');
      return [];
    }
  }

  // Web-compatible image display
  static Widget buildImageWidget(String path, {double? width, double? height, BoxFit? fit}) {
    if (kIsWeb) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: fit ?? BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            color: Colors.grey[300],
            child: const Icon(Icons.error, color: Colors.red),
          );
        },
      );
    } else {
      return Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit ?? BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            color: Colors.grey[300],
            child: const Icon(Icons.error, color: Colors.red),
          );
        },
      );
    }
  }

  static String getImagePath(XFile file) {
    return file.path;
  }
}

// ----------------- MODAL BOTTOM SHEET UTILS -----------------
class ModalUtils {
  static void showImageSourceModal(BuildContext context, {required Function() onGalleryTap, required Function() onCameraTap}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose Image Source',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.pinkAccent,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.pinkAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.photo_library, color: Colors.pinkAccent),
                ),
                title: const Text('Photo Gallery'),
                subtitle: const Text('Choose from your photos'),
                onTap: () {
                  Navigator.pop(context);
                  onGalleryTap();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.pinkAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.camera_alt, color: Colors.pinkAccent),
                ),
                title: const Text('Take Photo'),
                subtitle: const Text('Use your camera'),
                onTap: () {
                  Navigator.pop(context);
                  onCameraTap();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static void showReactionModal(BuildContext context, {required Function(String) onReactionSelected}) {
    final List<String> reactions = ['❤️', '😂', '😢', '😮', '👍', '🔥', '🎉', '💕'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Add Reaction',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.pinkAccent,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: reactions.map((reaction) => GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    onReactionSelected(reaction);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.pinkAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.pinkAccent.withOpacity(0.3)),
                    ),
                    child: Text(
                      reaction,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  static void showMemoryOptionsModal(BuildContext context, {required Function() onEdit, required Function() onDelete}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Memory Options',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.pinkAccent,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.edit, color: Colors.blue),
                ),
                title: const Text('Edit Memory'),
                onTap: () {
                  Navigator.pop(context);
                  onEdit();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.delete, color: Colors.red),
                ),
                title: const Text('Delete Memory'),
                onTap: () {
                  Navigator.pop(context);
                  onDelete();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static void showFilterModal(BuildContext context, {required Function(String) onFilterSelected}) {
    final List<Map<String, dynamic>> filters = [
      {'name': 'All', 'icon': Icons.all_inclusive},
      {'name': 'Recent', 'icon': Icons.access_time},
      {'name': 'Popular', 'icon': Icons.favorite},
      {'name': 'With Images', 'icon': Icons.photo},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Filter Memories',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.pinkAccent,
                ),
              ),
              const SizedBox(height: 20),
              ...filters.map((filter) => ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.pinkAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(filter['icon'] as IconData, color: Colors.pinkAccent),
                ),
                title: Text(filter['name'] as String),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  onFilterSelected(filter['name'] as String);
                },
              )).toList(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static void showSettingsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Settings',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.pinkAccent,
                ),
              ),
              const SizedBox(height: 30),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSettingsSection('Account', [
                      _buildSettingsItem(Icons.person, 'Edit Profile', Icons.arrow_forward_ios),
                      _buildSettingsItem(Icons.notifications, 'Notifications', Icons.toggle_on, isToggle: true),
                      _buildSettingsItem(Icons.privacy_tip, 'Privacy', Icons.arrow_forward_ios),
                    ]),
                    const SizedBox(height: 24),
                    _buildSettingsSection('Appearance', [
                      _buildSettingsItem(Icons.dark_mode, 'Dark Mode', Icons.toggle_off, isToggle: true),
                      _buildSettingsItem(Icons.language, 'Language', Icons.arrow_forward_ios),
                      _buildSettingsItem(Icons.font_download, 'Font Size', Icons.arrow_forward_ios),
                    ]),
                    const SizedBox(height: 24),
                    _buildSettingsSection('More', [
                      _buildSettingsItem(Icons.help, 'Help & Support', Icons.arrow_forward_ios),
                      _buildSettingsItem(Icons.info, 'About EverUs', Icons.arrow_forward_ios),
                      _buildSettingsItem(Icons.share, 'Share App', Icons.arrow_forward_ios),
                    ]),
                    const SizedBox(height: 40),
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const CircleAvatarOrbit()),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Logout'),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildSettingsSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.pinkAccent,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Column(children: children),
        ),
      ],
    );
  }

  static Widget _buildSettingsItem(IconData leadingIcon, String title, IconData trailingIcon, {bool isToggle = false}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.pinkAccent.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(leadingIcon, color: Colors.pinkAccent, size: 20),
      ),
      title: Text(title),
      trailing: isToggle
          ? Switch(
        value: true,
        activeColor: Colors.pinkAccent,
        onChanged: (value) {},
      )
          : Icon(trailingIcon, size: 16, color: Colors.grey),
      onTap: () {},
    );
  }
}

// ----------------- SPLASH SCREEN -----------------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoOpacityAnimation;
  late Animation<Offset> _textSlideAnimation;
  late Animation<double> _textOpacityAnimation;
  late Animation<double> _loadingOpacityAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Logo animations
    _logoScaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
    ));

    _logoOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
    ));

    // Text animations
    _textSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.4, 0.8, curve: Curves.easeOut),
    ));

    _textOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 0.9, curve: Curves.easeIn),
    ));

    // Loading animation
    _loadingOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.7, 1.0, curve: Curves.easeIn),
    ));

    _controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.red, Colors.pinkAccent, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated Logo
              ScaleTransition(
                scale: _logoScaleAnimation,
                child: FadeTransition(
                  opacity: _logoOpacityAnimation,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                          spreadRadius: 2,
                        ),
                      ],
                      border: Border.all(
                        color: Colors.white,
                        width: 4,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.pinkAccent,
                            ),
                            child: const Icon(
                              Icons.favorite,
                              size: 70,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Animated App Name
              SlideTransition(
                position: _textSlideAnimation,
                child: FadeTransition(
                  opacity: _textOpacityAnimation,
                  child: const Text(
                    'EverUs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      shadows: [
                        Shadow(
                          blurRadius: 15,
                          color: Colors.black45,
                          offset: Offset(3, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Animated Tagline
              SlideTransition(
                position: _textSlideAnimation,
                child: FadeTransition(
                  opacity: _textOpacityAnimation,
                  child: const Text(
                    'Your Story Starts Here',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Animated Loading Indicator
              FadeTransition(
                opacity: _loadingOpacityAnimation,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.white.withOpacity(0.8),
                    ),
                    backgroundColor: Colors.white.withOpacity(0.2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------- ONBOARDING SCREEN -----------------
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  final List<Map<String, String>> _pages = [
    {
      'image': 'assets/images/heart4.jpg',
      'title': 'Make friends by connecting with the world.',
      'subtitle':
      'Chat, message, and video call with people around the globe.'
    },
    {
      'image': 'assets/images/heart5.jpg',
      'title': 'Chat with strangers and make them your partners.',
      'subtitle':
      'Get to know each other and build beautiful relationships.'
    },
    {
      'image': 'assets/images/heart6.jpg',
      'title': 'Choose partners with common interests.',
      'subtitle':
      'Find people who share your passions and connect better.'
    },
  ];

  void _next() {
    if (_index < _pages.length - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CircleAvatarOrbit()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [Colors.red, Colors.pinkAccent, Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter),
        ),
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CircleAvatarOrbit())),
                child: const Text("Skip",
                    style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _index = i),
                itemCount: _pages.length,
                itemBuilder: (context, i) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // REPLACE THIS PART - Use Image.asset instead of Icon
                    Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          _pages[i]['image']!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.white,
                              child: const Icon(
                                Icons.heart_broken,
                                size: 80,
                                color: Colors.pinkAccent,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(_pages[i]['title']!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Text(_pages[i]['subtitle']!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 16)),
                    )
                  ],
                ),
              ),
            ),
            Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    _pages.length,
                        (i) => Container(
                      margin: const EdgeInsets.all(4),
                      width: _index == i ? 14 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: _index == i
                              ? Colors.white
                              : Colors.white38,
                          borderRadius: BorderRadius.circular(10)),
                    ))),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _next,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 14)),
              child: Text(
                  _index == _pages.length - 1 ? "Get Started" : "Next"),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }
}

// ----------------- INTRO / ORBIT SCREEN -----------------
class CircleAvatarOrbit extends StatefulWidget {
  const CircleAvatarOrbit({super.key});

  @override
  State<CircleAvatarOrbit> createState() => _CircleAvatarOrbitState();
}

class _CircleAvatarOrbitState extends State<CircleAvatarOrbit>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double radius = 120;

  List<String> avatars = [
    "assets/images/A1.png",
    "assets/images/T1.png",
    "assets/images/H1.png",
    "assets/images/B1.png",
  ];

  @override
  void initState() {
    super.initState();
    _controller =
    AnimationController(vsync: this, duration: const Duration(seconds: 12))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
        ),
        child: SafeArea(
          child: Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return SizedBox(
                    height: radius * 2 + 50,
                    width: radius * 2 + 50,
                    child: Stack(alignment: Alignment.center, children: [
                      CustomPaint(
                        size: Size(radius * 2, radius * 2),
                        painter: DottedCirclePainter(),
                      ),
                      // Center avatar with image
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: Image.asset(
                            "assets/images/R1.png",
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.favorite,
                                size: 60,
                                color: Colors.pinkAccent,
                              );
                            },
                          ),
                        ),
                      ),
                      // Orbiting avatars with images
                      ...List.generate(avatars.length, (index) {
                        double angle = (2 * pi / avatars.length) * index +
                            (_controller.value * 2 * pi);
                        double x = radius * cos(angle);
                        double y = radius * sin(angle);
                        return Positioned(
                          left: radius + x,
                          top: radius + y,
                          child: CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.white,
                            child: ClipOval(
                              child: Image.asset(
                                avatars[index],
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.person,
                                    size: 30,
                                    color: Colors.pinkAccent,
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      }),
                    ]),
                  );
                },
              ),
              const SizedBox(height: 40),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite, color: Colors.white, size: 36),
                  SizedBox(width: 8),
                  Text("EverUs",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold))
                ],
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.pinkAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RegistrationPage())),
                  child: const Text("Register Now"),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LoginPage())),
                  child: const Text("Sign In"),
                ),
              )
            ]),
          ),
        ),
      ),
    );
  }
}

// ----------------- DOTTED CIRCLE -----------------
class DottedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    double radius = size.width / 2;
    double dashLength = 8;
    double gapLength = 6;
    double circumference = 2 * pi * radius;
    int dashCount = (circumference ~/ (dashLength + gapLength));
    for (int i = 0; i < dashCount; i++) {
      double startAngle = (i * (dashLength + gapLength)) / radius;
      canvas.drawArc(Rect.fromCircle(center: Offset(radius, radius), radius: radius),
          startAngle, dashLength / radius, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ----------------- REGISTRATION PAGE -----------------
class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        await Future.delayed(const Duration(seconds: 2));

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration successful! Please login to continue.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );

        // Navigate to login page after a short delay
        Future.delayed(const Duration(seconds: 2), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          );
        });

      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.pink, Colors.red, Colors.orange],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Container(color: Colors.black.withOpacity(0.3)),
        Center(
          child: SingleChildScrollView(
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.pink.shade200, Colors.red.shade400],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text("Create Account",
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameController,
                      decoration: _field("Name", Icons.person),
                      validator: (v) => v!.isEmpty ? "Enter your name" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      decoration: _field("Email", Icons.email),
                      validator: (v) => v!.isEmpty ? "Enter your email" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: _field("Password", Icons.lock),
                      validator: (v) => v!.length < 6
                          ? "Password must be at least 6 chars"
                          : null,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.pink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        minimumSize: const Size(200, 50),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Text("Register", style: TextStyle(fontSize: 16)),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        );
                      },
                      child: const Text(
                        "Already have an account? Sign In",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        )
      ]),
    );
  }

  InputDecoration _field(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: Colors.red.shade400),
    filled: true,
    fillColor: Colors.white.withOpacity(0.8),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

// ----------------- LOGIN PAGE -----------------
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        await Future.delayed(const Duration(seconds: 2));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ProfilePhotosScreen(name: "User"),
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login successful (demo mode)')),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.pink, Colors.red, Colors.orange],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Container(color: Colors.black.withOpacity(0.3)),
        Center(
          child: SingleChildScrollView(
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.pink.shade200, Colors.red.shade400],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Login",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _email,
                        decoration: _field("Email", Icons.email),
                        validator: (v) => v!.isEmpty ? "Enter email" : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _pass,
                        obscureText: true,
                        decoration: _field("Password", Icons.lock),
                        validator: (v) => v!.isEmpty ? "Enter password" : null,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.pink,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                            : const Text("Sign In"),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const RegistrationPage()),
                          );
                        },
                        child: const Text(
                          "Don't have an account? Register",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  InputDecoration _field(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: Colors.red.shade400),
    filled: true,
    fillColor: Colors.white.withOpacity(0.8),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

// ----------------- PROFILE PHOTOS SCREEN -----------------
class ProfilePhotosScreen extends StatefulWidget {
  final String name;
  const ProfilePhotosScreen({super.key, required this.name});

  @override
  State<ProfilePhotosScreen> createState() => _ProfilePhotosScreenState();
}

class _ProfilePhotosScreenState extends State<ProfilePhotosScreen> {
  List<String?> profilePics = [null, null, null];

  Future<void> _pickImage(int index) async {
    try {
      final XFile? image = await ImageService.pickImage();
      if (image != null) {
        setState(() {
          profilePics[index] = ImageService.getImagePath(image);
        });
      }
    } catch (e) {
      print('Error picking image: $e');
    }
  }

  Future<void> _takePhoto(int index) async {
    try {
      final XFile? photo = await ImageService.takePhoto();
      if (photo != null) {
        setState(() {
          profilePics[index] = ImageService.getImagePath(photo);
        });
      }
    } catch (e) {
      print('Error taking photo: $e');
    }
  }

  Widget _buildImagePicker(int index) {
    return GestureDetector(
      onTap: () {
        ModalUtils.showImageSourceModal(
          context,
          onGalleryTap: () => _pickImage(index),
          onCameraTap: () => _takePhoto(index),
        );
      },
      child: Container(
        width: 120,
        height: 150,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: profilePics[index] == null
                ? [Colors.pink.shade100, Colors.red.shade100]
                : [Colors.white, Colors.white],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.pinkAccent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: profilePics[index] == null
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo, color: Colors.pinkAccent, size: 40),
            const SizedBox(height: 10),
            Text(
              'Add Photo ${index + 1}',
              style: const TextStyle(
                color: Colors.pinkAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        )
            : ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ImageService.buildImageWidget(
            profilePics[index]!,
            width: 120,
            height: 150,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_two, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_3, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_4, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_5, color: Colors.white, size: 16),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  'Add Your Photos',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Upload at least 3 photos to get better matches',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 40),

                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildImagePicker(0),
                          _buildImagePicker(1),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildImagePicker(2),
                          Container(
                            width: 120,
                            height: 150,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.pinkAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    onPressed: () {
                      if (profilePics.where((pic) => pic != null).length >= 2) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BasicInfoScreen(
                              name: widget.name,
                              profilePics: profilePics,
                            ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please add at least 2 photos'),
                            backgroundColor: Colors.pinkAccent,
                          ),
                        );
                      }
                    },
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- BASIC INFO SCREEN -----------------
class BasicInfoScreen extends StatefulWidget {
  final String name;
  final List<String?> profilePics;
  const BasicInfoScreen({super.key, required this.name, required this.profilePics});

  @override
  State<BasicInfoScreen> createState() => _BasicInfoScreenState();
}

class _BasicInfoScreenState extends State<BasicInfoScreen> {
  String? selectedGender;
  String? selectedPreference;
  DateTime? selectedDate;

  final List<String> genderOptions = ['Male', 'Female', 'Non-binary', 'Other'];
  final List<String> preferenceOptions = ['Men', 'Women', 'Everyone'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_3, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_4, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_5, color: Colors.white, size: 16),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  'Basic Information',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Tell us about yourself',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 40),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pink.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              DropdownButtonFormField<String>(
                                value: selectedGender,
                                decoration: InputDecoration(
                                  labelText: 'I am',
                                  labelStyle: const TextStyle(color: Colors.pinkAccent),
                                  filled: true,
                                  fillColor: Colors.pink.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: genderOptions.map((gender) {
                                  return DropdownMenuItem(
                                    value: gender,
                                    child: Text(
                                      gender,
                                      style: TextStyle(color: Colors.pink.shade800),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) => setState(() => selectedGender = value),
                              ),

                              const SizedBox(height: 20),

                              DropdownButtonFormField<String>(
                                value: selectedPreference,
                                decoration: InputDecoration(
                                  labelText: 'Interested in',
                                  labelStyle: const TextStyle(color: Colors.pinkAccent),
                                  filled: true,
                                  fillColor: Colors.pink.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: preferenceOptions.map((pref) {
                                  return DropdownMenuItem(
                                    value: pref,
                                    child: Text(
                                      pref,
                                      style: TextStyle(color: Colors.pink.shade800),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) => setState(() => selectedPreference = value),
                              ),

                              const SizedBox(height: 20),

                              GestureDetector(
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime(2000),
                                    firstDate: DateTime(1900),
                                    lastDate: DateTime.now(),
                                  );
                                  if (date != null) {
                                    setState(() => selectedDate = date);
                                  }
                                },
                                child: AbsorbPointer(
                                  child: TextFormField(
                                    decoration: InputDecoration(
                                      labelText: 'Date of Birth',
                                      labelStyle: const TextStyle(color: Colors.pinkAccent),
                                      filled: true,
                                      fillColor: Colors.pink.shade50,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      suffixIcon: Icon(Icons.calendar_today, color: Colors.pinkAccent),
                                    ),
                                    controller: TextEditingController(
                                        text: selectedDate != null
                                            ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                                            : ''
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.pinkAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    onPressed: selectedGender != null && selectedPreference != null && selectedDate != null
                        ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AboutYouScreen(
                            name: widget.name,
                            profilePics: widget.profilePics,
                            gender: selectedGender!,
                            preference: selectedPreference!,
                            dob: selectedDate!,
                          ),
                        ),
                      );
                    }
                        : null,
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- ABOUT YOU SCREEN -----------------
class AboutYouScreen extends StatefulWidget {
  final String name;
  final List<String?> profilePics;
  final String gender;
  final String preference;
  final DateTime dob;

  const AboutYouScreen({
    super.key,
    required this.name,
    required this.profilePics,
    required this.gender,
    required this.preference,
    required this.dob,
  });

  @override
  State<AboutYouScreen> createState() => _AboutYouScreenState();
}

class _AboutYouScreenState extends State<AboutYouScreen> {
  String? bio;
  List<String> interests = [];

  final List<String> interestOptions = [
    'Travel', 'Music', 'Sports', 'Reading', 'Cooking',
    'Gaming', 'Art', 'Dancing', 'Photography', 'Movies',
    'Fitness', 'Food', 'Technology', 'Nature', 'Fashion'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_4, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_5, color: Colors.white, size: 16),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  'About You',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'What makes you unique?',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 40),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pink.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              TextFormField(
                                maxLines: 4,
                                decoration: InputDecoration(
                                  labelText: 'Bio',
                                  labelStyle: TextStyle(color: Colors.pinkAccent),
                                  hintText: 'Tell people about yourself...',
                                  filled: true,
                                  fillColor: Colors.pink.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                onChanged: (value) => setState(() => bio = value),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 30),

                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pink.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Select your interests:',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              const SizedBox(height: 15),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: interestOptions.map((interest) {
                                  final isSelected = interests.contains(interest);
                                  return FilterChip(
                                    label: Text(
                                      interest,
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : Colors.pinkAccent,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    selected: isSelected,
                                    onSelected: (selected) {
                                      setState(() {
                                        if (selected) {
                                          interests.add(interest);
                                        } else {
                                          interests.remove(interest);
                                        }
                                      });
                                    },
                                    selectedColor: Colors.pinkAccent,
                                    backgroundColor: Colors.pink.shade50,
                                    checkmarkColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: isSelected ? Colors.pinkAccent : Colors.pink.shade200,
                                        width: 2,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.pinkAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    onPressed: bio != null && bio!.isNotEmpty && interests.isNotEmpty
                        ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdditionalDetailsScreen(
                            name: widget.name,
                            profilePics: widget.profilePics,
                            gender: widget.gender,
                            preference: widget.preference,
                            dob: widget.dob,
                            bio: bio!,
                            interests: interests,
                          ),
                        ),
                      );
                    }
                        : null,
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- ADDITIONAL DETAILS SCREEN -----------------
class AdditionalDetailsScreen extends StatefulWidget {
  final String name;
  final List<String?> profilePics;
  final String gender;
  final String preference;
  final DateTime dob;
  final String bio;
  final List<String> interests;

  const AdditionalDetailsScreen({
    super.key,
    required this.name,
    required this.profilePics,
    required this.gender,
    required this.preference,
    required this.dob,
    required this.bio,
    required this.interests,
  });

  @override
  State<AdditionalDetailsScreen> createState() => _AdditionalDetailsScreenState();
}

class _AdditionalDetailsScreenState extends State<AdditionalDetailsScreen> {
  final TextEditingController _jobController = TextEditingController();
  final TextEditingController _educationController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? _validateHeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your height';
    }
    final height = double.tryParse(value);
    if (height == null) {
      return 'Please enter a valid number';
    }
    if (height < 100 || height > 250) {
      return 'Please enter a height between 100-250 cm';
    }
    return null;
  }

  String? _validateField(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Please enter your $fieldName';
    }
    return null;
  }

  void _continueToNext() {
    if (_formKey.currentState!.validate()) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PreferencesScreen(
            name: widget.name,
            profilePics: widget.profilePics,
            gender: widget.gender,
            preference: widget.preference,
            dob: widget.dob,
            bio: widget.bio,
            interests: widget.interests,
            jobTitle: _jobController.text,
            education: _educationController.text,
            location: _locationController.text,
            height: double.tryParse(_heightController.text) ?? 0,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.looks_5, color: Colors.white, size: 16),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  'Additional Details',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Tell us more about yourself',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 40),

                Expanded(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.pink.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _jobController,
                              decoration: InputDecoration(
                                labelText: 'Job Title',
                                labelStyle: const TextStyle(color: Colors.pinkAccent),
                                filled: true,
                                fillColor: Colors.pink.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              validator: (value) => _validateField(value, 'job title'),
                            ),

                            const SizedBox(height: 20),

                            TextFormField(
                              controller: _educationController,
                              decoration: InputDecoration(
                                labelText: 'Education',
                                labelStyle: const TextStyle(color: Colors.pinkAccent),
                                filled: true,
                                fillColor: Colors.pink.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              validator: (value) => _validateField(value, 'education'),
                            ),

                            const SizedBox(height: 20),

                            TextFormField(
                              controller: _locationController,
                              decoration: InputDecoration(
                                labelText: 'Location',
                                labelStyle: const TextStyle(color: Colors.pinkAccent),
                                filled: true,
                                fillColor: Colors.pink.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              validator: (value) => _validateField(value, 'location'),
                            ),

                            const SizedBox(height: 20),

                            TextFormField(
                              controller: _heightController,
                              decoration: InputDecoration(
                                labelText: 'Height (cm)',
                                labelStyle: const TextStyle(color: Colors.pinkAccent),
                                filled: true,
                                fillColor: Colors.pink.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: _validateHeight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.pinkAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    onPressed: _continueToNext,
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- PREFERENCES SCREEN -----------------
class PreferencesScreen extends StatefulWidget {
  final String name;
  final List<String?> profilePics;
  final String gender;
  final String preference;
  final DateTime dob;
  final String bio;
  final List<String> interests;
  final String jobTitle;
  final String education;
  final String location;
  final double height;

  const PreferencesScreen({
    super.key,
    required this.name,
    required this.profilePics,
    required this.gender,
    required this.preference,
    required this.dob,
    required this.bio,
    required this.interests,
    required this.jobTitle,
    required this.education,
    required this.location,
    required this.height,
  });

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  RangeValues _ageRange = const RangeValues(18, 35);
  double _distanceRadius = 50;
  bool _isLoading = false;

  Future<void> _completeProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.delayed(const Duration(seconds: 2));
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => WelcomeScreen(name: widget.name)),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile completed successfully (demo mode)')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFF5F6D), Color(0xFFFFC371), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                    Expanded(
                      child: Container(
                        height: 4,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  'Your Preferences',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Set your matching preferences',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 40),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pink.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Age Range',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${_ageRange.start.round()} - ${_ageRange.end.round()} years',
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.pinkAccent,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 20),
                              RangeSlider(
                                values: _ageRange,
                                min: 18,
                                max: 80,
                                divisions: 62,
                                activeColor: Colors.pinkAccent,
                                inactiveColor: Colors.pink.shade100,
                                labels: RangeLabels(
                                  '${_ageRange.start.round()}',
                                  '${_ageRange.end.round()}',
                                ),
                                onChanged: (RangeValues values) {
                                  setState(() {
                                    _ageRange = values;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 30),

                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pink.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Distance Radius',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Within ${_distanceRadius.round()} km',
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.pinkAccent,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Slider(
                                value: _distanceRadius,
                                min: 1,
                                max: 100,
                                divisions: 99,
                                activeColor: Colors.pinkAccent,
                                inactiveColor: Colors.pink.shade100,
                                label: '${_distanceRadius.round()} km',
                                onChanged: (double value) {
                                  setState(() {
                                    _distanceRadius = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),

                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pink.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          margin: const EdgeInsets.only(top: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Profile Summary',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Name: ${widget.name}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              Text(
                                'Gender: ${widget.gender}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              Text(
                                'Interested in: ${widget.preference}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              Text(
                                'Interests: ${widget.interests.take(3).join(", ")}${widget.interests.length > 3 ? "..." : ""}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                              Text(
                                'Photos: ${widget.profilePics.where((pic) => pic != null).length}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.pinkAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.pinkAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    onPressed: _isLoading ? null : _completeProfile,
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
                      ),
                    )
                        : const Text(
                      'Complete Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- WELCOME SCREEN -----------------
class WelcomeScreen extends StatefulWidget {
  final String name;
  const WelcomeScreen({super.key, required this.name});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final EnhancedDataService _dataService = EnhancedDataService();
  int _currentIndex = 0;

  final List<Widget> _pages = [];

  @override
  void initState() {
    super.initState();
    _pages.addAll([
      HomeHub(name: widget.name, dataService: _dataService),
      MatchesPage(dataService: _dataService),
      ChatPage(dataService: _dataService),
      ProfilePage(dataService: _dataService),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: Colors.pinkAccent,
            unselectedItemColor: Colors.grey.shade600,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people),
                label: 'Matches',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat),
                label: 'Chat',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// [Rest of the code remains exactly the same - all the feature pages, services, etc.]
// ... [Include all the remaining code from the previous implementation] ...

// ----------------- APP COMPLETION AND CLEANUP -----------------

// Dispose method for the main app to clean up resources
void disposeApp() {
  APIService.dispose();
  RealTimeService.dispose();
  // Dispose any other services that need cleanup
}

// Enhanced error handling wrapper
class ErrorHandler {
  static void setup() {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      // Log to crash reporting service
      _logError(details.exceptionAsString(), details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      _logError(error.toString(), stack);
      return true;
    };
  }

  static void _logError(String error, StackTrace? stack) {
    // Implement your error logging service here
    print('Error: $error');
    if (stack != null) {
      print('Stack: $stack');
    }
  }
}

// App configuration
class AppConfig {
  static const String appName = 'EverUs';
  static const String version = '1.0.0';
  static const bool isDebug = kDebugMode;

  static void printConfig() {
    if (isDebug) {
      print('$appName v$version - Debug Mode');
    }
  }
}




// ----------------- NEW FEATURE PAGES -----------------

// 1. AI COMPATIBILITY PAGE
class AICompatibilityPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const AICompatibilityPage({super.key, required this.dataService});

  @override
  State<AICompatibilityPage> createState() => _AICompatibilityPageState();
}

class _AICompatibilityPageState extends State<AICompatibilityPage> {
  Map<String, dynamic>? compatibilityData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCompatibilityData();
  }

  Future<void> _loadCompatibilityData() async {
    setState(() => isLoading = true);
    try {
      final data = await AIService.getCompatibilityAnalysis('user1', 'user2');
      setState(() => compatibilityData = data);
    } catch (e) {
      // Handle error
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('AI Compatibility',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Compatibility Score
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.pinkAccent, Colors.purpleAccent],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(30),
                child: Column(
                  children: [
                    const Text(
                      'Compatibility Score',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      '${compatibilityData?['compatibilityScore'] ?? 0}%',
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Excellent Match!',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Strengths
            _buildSection('Strengths', compatibilityData?['strengths'] ?? []),

            const SizedBox(height: 20),

            // Growth Areas
            _buildSection('Growth Areas', compatibilityData?['growthAreas'] ?? []),

            const SizedBox(height: 20),

            // Recommendations
            _buildSection('AI Recommendations', compatibilityData?['recommendations'] ?? []),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<dynamic> items) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.pinkAccent,
              ),
            ),
            const SizedBox(height: 12),
            ...items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green.shade600, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text(item.toString())),
                ],
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }
}

// 2. DATE PLANNING ASSISTANT
class DatePlanningPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const DatePlanningPage({super.key, required this.dataService});

  @override
  State<DatePlanningPage> createState() => _DatePlanningPageState();
}

class _DatePlanningPageState extends State<DatePlanningPage> {
  Map<String, dynamic>? dateSuggestions;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDateSuggestions();
  }

  Future<void> _loadDateSuggestions() async {
    setState(() => isLoading = true);
    try {
      final suggestions = await widget.dataService.getAIDateSuggestions();
      setState(() => dateSuggestions = suggestions);
    } catch (e) {
      // Handle error
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Date Planning',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Weather-based suggestions
            if (dateSuggestions?['weather'] != null)
              _buildWeatherCard(dateSuggestions!['weather']),

            const SizedBox(height: 20),

            // Nearby spots
            if (dateSuggestions?['spots'] != null)
              _buildSpotsCard(dateSuggestions!['spots']),

            const SizedBox(height: 20),

            // AI Recommendation
            if (dateSuggestions?['aiRecommendation'] != null)
              _buildAICard(dateSuggestions!['aiRecommendation']),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherCard(Map<String, dynamic> weather) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.wb_sunny, color: Colors.orange),
                SizedBox(width: 12),
                Text(
                  'Weather-Based Suggestions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.pinkAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Condition: ${weather['condition']}'),
            Text('Temperature: ${weather['temperature']}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (weather['suggestions'] as List).map((suggestion) => Chip(
                label: Text(suggestion.toString()),
                backgroundColor: Colors.pink.shade50,
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpotsCard(List<Map<String, dynamic>> spots) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.location_on, color: Colors.red),
                SizedBox(width: 12),
                Text(
                  'Nearby Date Spots',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.pinkAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...spots.map((spot) => ListTile(
              leading: const Icon(Icons.place, color: Colors.pinkAccent),
              title: Text(spot['name'].toString()),
              subtitle: Text('${spot['type']} • ${spot['distance']} • ${spot['rating']} ⭐'),
              trailing: Text(spot['price'].toString()),
            )).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildAICard(String recommendation) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(Icons.auto_awesome, color: Colors.purple, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI Recommendation',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.pinkAccent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(recommendation),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 3. RELATIONSHIP ANALYTICS
class AnalyticsPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const AnalyticsPage({super.key, required this.dataService});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  Map<String, dynamic>? analyticsData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => isLoading = true);
    try {
      final data = await widget.dataService.fetchUserAnalytics();
      setState(() => analyticsData = data);
    } catch (e) {
      // Handle error
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Relationship Analytics',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Stats Overview
            _buildStatsOverview(),

            const SizedBox(height: 20),

            // Trends
            if (analyticsData?['trends'] != null)
              _buildTrendsCard(analyticsData!['trends']),

            const SizedBox(height: 20),

            // Recommendations
            if (analyticsData?['recommendations'] != null)
              _buildRecommendationsCard(analyticsData!['recommendations']),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsOverview() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Relationship Overview',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.pinkAccent,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Memories', analyticsData?['memoriesCount']?.toString() ?? '0'),
                _buildStatItem('Messages', analyticsData?['messagesExchanged']?.toString() ?? '0'),
                _buildStatItem('Dates', analyticsData?['datesPlanned']?.toString() ?? '0'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Mood', analyticsData?['moodAverage'] ?? 'Neutral'),
                _buildStatItem('Progress', analyticsData?['weeklyProgress'] ?? '0%'),
                _buildStatItem('Engagement', analyticsData?['engagementScore'] ?? 'Moderate'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.pinkAccent,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildTrendsCard(Map<String, dynamic> trends) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Relationship Trends',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.pinkAccent,
              ),
            ),
            const SizedBox(height: 12),
            _buildTrendItem('Communication', trends['communicationFrequency'].toString()),
            _buildTrendItem('Mood Correlation', trends['moodCorrelation'].toString()),
            _buildTrendItem('Activity Diversity', trends['activityDiversity'].toString()),
            _buildTrendItem('Growth Trend', trends['growthTrend'].toString()),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendItem(String label, String value) {
    Color color = Colors.green;
    if (value.toLowerCase().contains('low') || value.toLowerCase().contains('negative')) {
      color = Colors.red;
    } else if (value.toLowerCase().contains('moderate')) {
      color = Colors.orange;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard(List<dynamic> recommendations) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber),
                SizedBox(width: 12),
                Text(
                  'AI Suggestions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.pinkAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...recommendations.map((rec) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.arrow_forward, color: Colors.pinkAccent, size: 16),
                  const SizedBox(width: 12),
                  Expanded(child: Text(rec.toString())),
                ],
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }
}

// 4. PREMIUM FEATURES PAGE
class PremiumPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const PremiumPage({super.key, required this.dataService});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  bool isPurchasing = false;

  Future<void> _purchasePremium() async {
    setState(() => isPurchasing = true);
    try {
      final result = await PaymentService.purchasePremiumSubscription('premium_monthly');
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Premium subscription activated!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchase failed. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => isPurchasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Premium Features',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Premium Header
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.pinkAccent, Colors.purpleAccent],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(30),
                child: Column(
                  children: [
                    const Icon(Icons.workspace_premium, size: 80, color: Colors.white),
                    const SizedBox(height: 16),
                    const Text(
                      'EverUs Premium',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Unlock the full potential of your relationship',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Features List
            _buildFeatureItem(
                Icons.auto_awesome,
                'AI Compatibility Analysis',
                'Deep insights into your relationship dynamics'
            ),
            _buildFeatureItem(
                Icons.analytics,
                'Advanced Analytics',
                'Detailed relationship statistics and trends'
            ),
            _buildFeatureItem(
                Icons.videocam,
                'Unlimited Video Calls',
                'HD video calls with your matches'
            ),
            _buildFeatureItem(
                Icons.cloud,
                'Cloud Backup & Sync',
                'Secure backup across all your devices'
            ),
            _buildFeatureItem(
                Icons.gpp_good,
                'Enhanced Privacy',
                'Advanced privacy controls and security'
            ),

            const SizedBox(height: 30),

            // Pricing Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Premium Plan',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '\$9.99',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    const Text(
                      'per month',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isPurchasing ? null : _purchasePremium,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pinkAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isPurchasing
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : const Text(
                          'Get Premium',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '7-day free trial • Cancel anytime',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.pinkAccent, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.check_circle, color: Colors.green, size: 24),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED SHARED MEMORIES WITH MODERN UI -----------------
class SharedMemoriesPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const SharedMemoriesPage({super.key, required this.dataService});

  @override
  State<SharedMemoriesPage> createState() => _SharedMemoriesPageState();
}

class _SharedMemoriesPageState extends State<SharedMemoriesPage> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  List<XFile?> _selectedImages = [];
  bool _isLoading = false;
  int? _selectedMemoryIndex;
  bool _showComments = false;

  Future<void> _pickImages() async {
    setState(() => _isLoading = true);
    try {
      final List<XFile?> images = await ImageService.pickMultipleImages();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images);
        });
      }
    } catch (e) {
      _showError('Failed to pick images: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _takePhoto() async {
    setState(() => _isLoading = true);
    try {
      final XFile? photo = await ImageService.takePhoto();
      if (photo != null) {
        setState(() {
          _selectedImages.add(photo);
        });
      }
    } catch (e) {
      _showError('Failed to take photo: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _addMemory() {
    if (_descriptionController.text.trim().isEmpty && _selectedImages.isEmpty) {
      _showError('Please add a description or image');
      return;
    }

    widget.dataService.addMemory({
      'description': _descriptionController.text.trim(),
      'images': _selectedImages.map((file) => file?.path).toList(),
      'timestamp': DateTime.now(),
    });

    _clearForm();
    _showSuccess('Memory added successfully!');
  }

  void _clearForm() {
    _descriptionController.clear();
    setState(() => _selectedImages.clear());
  }

  void _likeMemory(int index) {
    setState(() => widget.dataService.likeMemory(index));
  }

  void _addComment(int index) {
    if (_commentController.text.trim().isNotEmpty) {
      widget.dataService.addComment(index, _commentController.text.trim());
      _commentController.clear();
      setState(() {});
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  Widget _buildImageGrid() {
    if (_selectedImages.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Text(
          'Selected Images:',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pinkAccent),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _selectedImages.length,
            itemBuilder: (context, index) {
              final image = _selectedImages[index];
              if (image == null) return const SizedBox();

              return Stack(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(
                        image: kIsWeb
                            ? NetworkImage(image.path) as ImageProvider
                            : FileImage(File(image.path)),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 12,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedImages.removeAt(index)),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMemoryCard(Map<String, dynamic> memory, int index) {
    final bool hasImages = memory['images'] != null && (memory['images'] as List).isNotEmpty;
    final int likeCount = memory['likes'] ?? 0;
    final List<dynamic> comments = memory['comments'] ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImages) ...[
            SizedBox(
              height: 200,
              child: PageView.builder(
                itemCount: (memory['images'] as List).length,
                itemBuilder: (context, imgIndex) {
                  final imagePath = memory['images'][imgIndex];
                  return ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    child: ImageService.buildImageWidget(
                      imagePath.toString(),
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  );
                },
              ),
            ),
          ],

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (memory['description'] != null && memory['description'].toString().isNotEmpty) ...[
                  Text(
                    memory['description'].toString(),
                    style: const TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                ],

                Row(
                  children: [
                    _buildActionButton(
                      Icons.favorite,
                      'Like ($likeCount)',
                          () => _likeMemory(index),
                      Colors.red,
                    ),
                    const SizedBox(width: 20),
                    _buildActionButton(
                      Icons.comment,
                      'Comment (${comments.length})',
                          () => setState(() {
                        _selectedMemoryIndex = index;
                        _showComments = !_showComments;
                      }),
                      Colors.blue,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {
                        ModalUtils.showMemoryOptionsModal(
                          context,
                          onEdit: () {
                            _showSuccess('Edit feature coming soon!');
                          },
                          onDelete: () {
                            _showSuccess('Delete feature coming soon!');
                          },
                        );
                      },
                    ),
                    Text(
                      _formatTimeAgo(memory['timestamp'] as DateTime),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),

                if (_showComments && _selectedMemoryIndex == index) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text(
                    'Comments:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pinkAccent),
                  ),
                  const SizedBox(height: 8),
                  ...comments.map((comment) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.pinkAccent,
                          child: Icon(Icons.person, size: 16, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (comment as Map)['text'].toString(),
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatTimeAgo((comment)['timestamp'] as DateTime),
                                style: const TextStyle(color: Colors.grey, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )).toList(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          decoration: InputDecoration(
                            hintText: 'Add a comment...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      CircleAvatar(
                        backgroundColor: Colors.pinkAccent,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white, size: 20),
                          onPressed: () => _addComment(index),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String text, VoidCallback onTap, Color color) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return DateFormat('MMM d, yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Shared Memories',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              ModalUtils.showFilterModal(
                context,
                onFilterSelected: (filter) {
                  _showSuccess('Filtered by: $filter');
                },
              );
            },
          ),
          if (_selectedImages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              onPressed: _clearForm,
              tooltip: 'Clear all',
            ),
        ],
      ),
      body: Column(
        children: [
          // Add Memory Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.add_photo_alternate, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Create New Memory',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                ElevatedButton.icon(
                  onPressed: _isLoading ? null : () {
                    ModalUtils.showImageSourceModal(
                      context,
                      onGalleryTap: _pickImages,
                      onCameraTap: _takePhoto,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  icon: _isLoading
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.add_a_photo),
                  label: const Text('Add Photos', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),

                _buildImageGrid(),

                const SizedBox(height: 16),
                TextField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Memory Description',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    hintText: 'Share your special moment...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _addMemory,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Save Memory', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Memories List
          Expanded(
            child: widget.dataService.memories.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.photo_library, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No memories yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your first memory to get started!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.memories.length,
              itemBuilder: (context, index) {
                final memory = widget.dataService.memories.reversed.toList()[index];
                return _buildMemoryCard(memory, widget.dataService.memories.length - 1 - index);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED SPECIAL DATES WITH MODERN UI -----------------
class SpecialDatesPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const SpecialDatesPage({super.key, required this.dataService});

  @override
  State<SpecialDatesPage> createState() => _SpecialDatesPageState();
}

class _SpecialDatesPageState extends State<SpecialDatesPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedType = 'anniversary';
  bool _showCountdown = true;

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  void _addDate() {
    if (_titleController.text.isEmpty) return;

    widget.dataService.addSpecialDate({
      'title': _titleController.text,
      'description': _descriptionController.text,
      'date': _selectedDate,
      'type': _selectedType,
    });

    _titleController.clear();
    _descriptionController.clear();
    setState(() {});
    _showSuccess('Special date added!');
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.pinkAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _getCountdown(DateTime date) {
    final now = DateTime.now();
    final nextDate = DateTime(now.year, date.month, date.day);
    final difference = nextDate.isBefore(now)
        ? DateTime(now.year + 1, date.month, date.day).difference(now)
        : nextDate.difference(now);

    return '${difference.inDays} days';
  }

  Color _getDateColor(String type) {
    switch (type) {
      case 'anniversary': return Colors.pinkAccent;
      case 'birthday': return Colors.blueAccent;
      case 'first_date': return Colors.purpleAccent;
      default: return Colors.orangeAccent;
    }
  }

  Widget _buildDateCard(Map<String, dynamic> date, int index) {
    final bool isPast = (date['date'] as DateTime).isBefore(DateTime.now());
    final String countdown = _getCountdown(date['date'] as DateTime);
    final Color dateColor = _getDateColor(date['type'].toString());

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              dateColor.withOpacity(0.05),
              dateColor.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: dateColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_getDateIcon(date['type'].toString()), color: dateColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      date['title'].toString(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: dateColor,
                      ),
                    ),
                  ),
                  if (_showCountdown)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isPast ? Colors.orange.shade100 : Colors.green.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isPast ? 'Passed' : countdown,
                        style: TextStyle(
                          color: isPast ? Colors.orange.shade800 : Colors.green.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (date['description'] != null && date['description'].toString().isNotEmpty)
                Text(
                  date['description'].toString(),
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('MMMM d, yyyy').format(date['date'] as DateTime),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: dateColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      date['type'].toString().replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        color: dateColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getDateIcon(String type) {
    switch (type) {
      case 'anniversary': return Icons.favorite;
      case 'birthday': return Icons.cake;
      case 'first_date': return Icons.star;
      default: return Icons.event;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Special Dates',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_showCountdown ? Icons.timer_off : Icons.timer, color: Colors.white),
            onPressed: () => setState(() => _showCountdown = !_showCountdown),
          ),
        ],
      ),
      body: Column(
        children: [
          // Add Date Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.event, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Add Special Date',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  decoration: InputDecoration(
                    labelText: 'Date Type',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'anniversary',
                      child: Row(
                        children: [
                          Icon(Icons.favorite, color: Colors.pinkAccent),
                          const SizedBox(width: 8),
                          const Text('Anniversary'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'birthday',
                      child: Row(
                        children: [
                          Icon(Icons.cake, color: Colors.blueAccent),
                          const SizedBox(width: 8),
                          const Text('Birthday'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'first_date',
                      child: Row(
                        children: [
                          Icon(Icons.star, color: Colors.purpleAccent),
                          const SizedBox(width: 8),
                          const Text('First Date'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'other',
                      child: Row(
                        children: [
                          Icon(Icons.event, color: Colors.orangeAccent),
                          const SizedBox(width: 8),
                          const Text('Other'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedType = value!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Title',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _selectDate,
                  child: AbsorbPointer(
                    child: TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Date',
                        labelStyle: const TextStyle(color: Colors.pinkAccent),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        suffixIcon: Icon(Icons.calendar_today, color: Colors.pinkAccent),
                      ),
                      controller: TextEditingController(
                        text: DateFormat('MMMM d, yyyy').format(_selectedDate),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addDate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Add Special Date', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Dates List
          Expanded(
            child: widget.dataService.specialDates.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No special dates yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your first special date to get started!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.specialDates.length,
              itemBuilder: (context, index) {
                final date = widget.dataService.specialDates.reversed.toList()[index];
                return _buildDateCard(date, index);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED DAILY NOTES WITH MODERN UI -----------------
class DailyNotesPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const DailyNotesPage({super.key, required this.dataService});

  @override
  State<DailyNotesPage> createState() => _DailyNotesPageState();
}

class _DailyNotesPageState extends State<DailyNotesPage> {
  final TextEditingController _noteController = TextEditingController();
  String _selectedType = 'love_note';

  void _addNote() {
    if (_noteController.text.isEmpty) return;

    widget.dataService.addDailyNote({
      'content': _noteController.text,
      'type': _selectedType,
    });

    _noteController.clear();
    setState(() {});
    _showSuccess('Note added!');
  }

  void _addReaction(int index, String reaction) {
    widget.dataService.addReactionToNote(index, reaction);
    setState(() {});
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.pinkAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Color _getNoteColor(String type) {
    switch (type) {
      case 'love_note': return Colors.pinkAccent;
      case 'quote': return Colors.purpleAccent;
      case 'thought': return Colors.blueAccent;
      default: return Colors.orangeAccent;
    }
  }

  Widget _buildNoteCard(Map<String, dynamic> note, int index) {
    final List<dynamic> reactions = note['reactions'] ?? [];
    final Color noteColor = _getNoteColor(note['type'].toString());

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              noteColor.withOpacity(0.05),
              noteColor.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: noteColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_getNoteIcon(note['type'].toString()), color: noteColor, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    note['type'].toString().replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: noteColor,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    DateFormat('h:mm a').format(note['createdAt'] as DateTime),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                note['content'].toString(),
                style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
              ),
              const SizedBox(height: 16),

              if (reactions.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  children: reactions.map((reaction) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: noteColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      reaction.toString(),
                      style: const TextStyle(fontSize: 12),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 12),
              ],

              Row(
                children: [
                  Text(
                    'React:',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      ModalUtils.showReactionModal(
                        context,
                        onReactionSelected: (reaction) => _addReaction(index, reaction),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.pinkAccent.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_reaction, size: 16, color: Colors.pinkAccent),
                          const SizedBox(width: 6),
                          Text('Add Reaction', style: TextStyle(color: Colors.pinkAccent, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Text(
                DateFormat('MMM d, yyyy').format(note['createdAt'] as DateTime),
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getNoteIcon(String type) {
    switch (type) {
      case 'love_note': return Icons.favorite;
      case 'quote': return Icons.format_quote;
      case 'thought': return Icons.psychology;
      default: return Icons.note;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Daily Notes',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: Column(
        children: [
          // Add Note Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.note_add, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Add Daily Note',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _noteController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Your Note',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    hintText: 'Share your thoughts, quotes, or love notes...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addNote,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Add Note', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Notes List
          Expanded(
            child: widget.dataService.dailyNotes.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No notes yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your first note to get started!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.dailyNotes.length,
              itemBuilder: (context, index) {
                final note = widget.dataService.dailyNotes.reversed.toList()[index];
                return _buildNoteCard(note, widget.dataService.dailyNotes.length - 1 - index);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED CONNECTION TRACKER WITH MODERN UI -----------------
class ConnectionTrackerPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const ConnectionTrackerPage({super.key, required this.dataService});

  @override
  State<ConnectionTrackerPage> createState() => _ConnectionTrackerPageState();
}

class _ConnectionTrackerPageState extends State<ConnectionTrackerPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  void _addMilestone() {
    if (_titleController.text.isEmpty) return;

    widget.dataService.addMilestone({
      'title': _titleController.text,
      'description': _descriptionController.text,
      'date': _selectedDate,
    });

    _titleController.clear();
    _descriptionController.clear();
    setState(() {});
    _showSuccess('Milestone added!');
  }

  void _updateProgress(int index, double progress) {
    widget.dataService.updateMilestoneProgress(index, progress);
    setState(() {});
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.pinkAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Widget _buildMilestoneCard(Map<String, dynamic> milestone, int index) {
    final double progress = milestone['progress'] ?? 0.0;
    final int daysAgo = DateTime.now().difference(milestone['date'] as DateTime).inDays;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.pinkAccent.withOpacity(0.05),
              Colors.purpleAccent.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.pinkAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.flag, color: Colors.pinkAccent, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      milestone['title'].toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (milestone['description'] != null && milestone['description'].toString().isNotEmpty)
                Text(
                  milestone['description'].toString(),
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                ),
              const SizedBox(height: 16),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Progress:', style: TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text('${(progress * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.pinkAccent)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey.shade200,
                    color: Colors.pinkAccent,
                    borderRadius: BorderRadius.circular(10),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: progress,
                    onChanged: (value) => _updateProgress(index, value),
                    activeColor: Colors.pinkAccent,
                    inactiveColor: Colors.pink.shade100,
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('MMM d, yyyy').format(milestone['date'] as DateTime),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const Spacer(),
                  Text(
                    '$daysAgo days ago',
                    style: const TextStyle(
                      color: Colors.pinkAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Connection Tracker',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: Column(
        children: [
          // Add Milestone Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.add_chart, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Add Milestone',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Milestone Title',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    filled: true,
                    fillColor: Colors.pink.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    filled: true,
                    fillColor: Colors.pink.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _selectDate,
                  child: AbsorbPointer(
                    child: TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Date',
                        labelStyle: const TextStyle(color: Colors.pinkAccent),
                        filled: true,
                        fillColor: Colors.pink.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: Icon(Icons.calendar_today, color: Colors.pinkAccent),
                      ),
                      controller: TextEditingController(
                        text: DateFormat('MMMM d, yyyy').format(_selectedDate),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addMilestone,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Add Milestone', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Milestones List
          Expanded(
            child: widget.dataService.milestones.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.flag, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No milestones yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your first milestone to track your progress!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.milestones.length,
              itemBuilder: (context, index) {
                final milestone = widget.dataService.milestones.reversed.toList()[index];
                return _buildMilestoneCard(milestone, widget.dataService.milestones.length - 1 - index);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED MOOD SYNC WITH MODERN UI -----------------
class MoodSyncPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const MoodSyncPage({super.key, required this.dataService});

  @override
  State<MoodSyncPage> createState() => _MoodSyncPageState();
}

class _MoodSyncPageState extends State<MoodSyncPage> {
  final List<Map<String, dynamic>> _moods = [
    {'emoji': '😊', 'name': 'Happy', 'color': Colors.orange},
    {'emoji': '😍', 'name': 'In Love', 'color': Colors.pink},
    {'emoji': '😢', 'name': 'Sad', 'color': Colors.blue},
    {'emoji': '😡', 'name': 'Angry', 'color': Colors.red},
    {'emoji': '😴', 'name': 'Tired', 'color': Colors.purple},
    {'emoji': '😎', 'name': 'Cool', 'color': Colors.green},
    {'emoji': '🤔', 'name': 'Thoughtful', 'color': Colors.brown},
    {'emoji': '😇', 'name': 'Blessed', 'color': Colors.cyan},
  ];

  double _intensity = 5.0;

  void _setMood(Map<String, dynamic> mood) {
    widget.dataService.setMood(mood['emoji'].toString(), intensity: _intensity.round());
    setState(() {});
    _showSuccess('Mood set to ${mood['name']}!');
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.pinkAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Mood Sync',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Current Mood Section
            if (widget.dataService.currentMood.isNotEmpty)
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.pinkAccent.withOpacity(0.1),
                        Colors.purpleAccent.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'Your Current Mood',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.pinkAccent,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.dataService.currentMood,
                          style: const TextStyle(fontSize: 48),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Set just now',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // Mood Intensity Section
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_graph, color: Colors.pinkAccent),
                        SizedBox(width: 12),
                        Text(
                          'Mood Intensity',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.pinkAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Slider(
                      value: _intensity,
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: _intensity.round().toString(),
                      activeColor: Colors.pinkAccent,
                      inactiveColor: Colors.pink.shade100,
                      onChanged: (value) => setState(() => _intensity = value),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Intensity: ${_intensity.round()}/10',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Mood Selection Section
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.mood, color: Colors.pinkAccent),
                        SizedBox(width: 12),
                        Text(
                          'How are you feeling today?',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.pinkAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _moods.map((mood) {
                        return GestureDetector(
                          onTap: () => _setMood(mood),
                          child: Container(
                            width: 80,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: (mood['color'] as Color).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: mood['color'] as Color,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (mood['color'] as Color).withOpacity(0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  mood['emoji'].toString(),
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  mood['name'].toString(),
                                  style: TextStyle(
                                    color: mood['color'] as Color,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Mood History Section
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.history, color: Colors.pinkAccent),
                        SizedBox(width: 12),
                        Text(
                          'Mood History',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.pinkAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    widget.dataService.moodHistory.isEmpty
                        ? Column(
                      children: [
                        Icon(Icons.mood, size: 60, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text(
                          'No mood history yet',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    )
                        : Column(
                      children: widget.dataService.moodHistory.reversed.take(5).map((mood) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Text(mood['mood'].toString(), style: const TextStyle(fontSize: 24)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateFormat('MMM d, yyyy • h:mm a').format(mood['timestamp'] as DateTime),
                                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                                    ),
                                    if (mood['intensity'] != null)
                                      Text(
                                        'Intensity: ${mood['intensity']}/10',
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- ENHANCED GIFT IDEAS WITH MODERN UI -----------------
class GiftIdeasPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const GiftIdeasPage({super.key, required this.dataService});

  @override
  State<GiftIdeasPage> createState() => _GiftIdeasPageState();
}

class _GiftIdeasPageState extends State<GiftIdeasPage> {
  final TextEditingController _ideaController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String _selectedPriority = 'medium';

  void _addGiftIdea() {
    if (_ideaController.text.isEmpty) return;

    widget.dataService.addGiftIdea({
      'idea': _ideaController.text,
      'description': _descriptionController.text,
      'priority': _selectedPriority,
      'isCompleted': false,
    });

    _ideaController.clear();
    _descriptionController.clear();
    setState(() {});
    _showSuccess('Gift idea added!');
  }

  void _toggleCompletion(int index) {
    setState(() {
      widget.dataService.giftIdeas[index]['isCompleted'] =
      !(widget.dataService.giftIdeas[index]['isCompleted'] ?? false);
    });
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.pinkAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high': return Colors.red;
      case 'medium': return Colors.orange;
      case 'low': return Colors.green;
      default: return Colors.grey;
    }
  }

  Widget _buildGiftIdeaCard(Map<String, dynamic> idea, int index) {
    final Color priorityColor = _getPriorityColor(idea['priority'].toString());

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              priorityColor.withOpacity(0.05),
              priorityColor.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Checkbox(
                value: idea['isCompleted'] ?? false,
                onChanged: (_) => _toggleCompletion(index),
                activeColor: priorityColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      idea['idea'].toString(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        decoration: idea['isCompleted'] ?? false ? TextDecoration.lineThrough : TextDecoration.none,
                        color: idea['isCompleted'] ?? false ? Colors.grey : Colors.black87,
                      ),
                    ),
                    if (idea['description'] != null && idea['description'].toString().isNotEmpty)
                      Column(
                        children: [
                          const SizedBox(height: 6),
                          Text(
                            idea['description'].toString(),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                              decoration: idea['isCompleted'] ?? false ? TextDecoration.lineThrough : TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: priorityColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: priorityColor),
                          ),
                          child: Text(
                            idea['priority'].toString().toUpperCase(),
                            style: TextStyle(
                              color: priorityColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          DateFormat('MMM d, yyyy').format(idea['createdAt'] as DateTime),
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Gift Ideas',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: Column(
        children: [
          // Add Gift Idea Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.card_giftcard, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Add Gift Idea',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _ideaController,
                  decoration: InputDecoration(
                    labelText: 'Gift Idea',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    hintText: 'e.g., Romantic dinner, Personalized jewelry...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    hintText: 'Add details about this gift idea...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedPriority,
                  decoration: InputDecoration(
                    labelText: 'Priority',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'high',
                      child: Row(
                        children: [
                          Icon(Icons.error, color: Colors.red),
                          const SizedBox(width: 8),
                          const Text('High Priority'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'medium',
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: Colors.orange),
                          const SizedBox(width: 8),
                          const Text('Medium Priority'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'low',
                      child: Row(
                        children: [
                          Icon(Icons.info, color: Colors.green),
                          const SizedBox(width: 8),
                          const Text('Low Priority'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedPriority = value!),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addGiftIdea,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Add Gift Idea', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Gift Ideas List
          Expanded(
            child: widget.dataService.giftIdeas.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.card_giftcard, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No gift ideas yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your first gift idea to get started!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.giftIdeas.length,
              itemBuilder: (context, index) {
                final idea = widget.dataService.giftIdeas.reversed.toList()[index];
                return _buildGiftIdeaCard(idea, widget.dataService.giftIdeas.length - 1 - index);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED SECRET ALBUM WITH MODERN UI -----------------
class SecretAlbumPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const SecretAlbumPage({super.key, required this.dataService});

  @override
  State<SecretAlbumPage> createState() => _SecretAlbumPageState();
}

class _SecretAlbumPageState extends State<SecretAlbumPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  bool _isUnlocked = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Secret Album',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: _isUnlocked ? _buildUnlockedContent() : _buildLockedContent(),
    );
  }

  Widget _buildLockedContent() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.lock,
                    size: 80,
                    color: Colors.pinkAccent,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Secret Album Locked',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.pinkAccent,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Enter your passcode to view private memories',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 200,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _isUnlocked = true;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pinkAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: const Text('Unlock Album', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnlockedContent() {
    return Column(
      children: [
        // Add Secret Memory Section
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.pink.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.lock_open, color: Colors.pinkAccent, size: 24),
                  const SizedBox(width: 12),
                  const Text(
                    'Add Secret Memory',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.pinkAccent,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.lock, color: Colors.pinkAccent),
                    onPressed: () {
                      setState(() {
                        _isUnlocked = false;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  labelStyle: const TextStyle(color: Colors.pinkAccent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contentController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Secret Memory',
                  labelStyle: const TextStyle(color: Colors.pinkAccent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  hintText: 'Write your private thoughts or memories...',
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (_titleController.text.isNotEmpty && _contentController.text.isNotEmpty) {
                    widget.dataService.addSecretMemory({
                      'title': _titleController.text,
                      'content': _contentController.text,
                    });
                    _titleController.clear();
                    _contentController.clear();
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Secret memory added successfully!'),
                        backgroundColor: Colors.pinkAccent,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: const Text('Add Secret Memory', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ],
          ),
        ),

        // Secret Memories List
        Expanded(
          child: widget.dataService.secretMemories.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock, size: 80, color: Colors.grey.shade400),
                const SizedBox(height: 20),
                const Text(
                  'No secret memories yet',
                  style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your private memories will appear here',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: widget.dataService.secretMemories.length,
            itemBuilder: (context, index) {
              final memory = widget.dataService.secretMemories.reversed.toList()[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.purpleAccent.withOpacity(0.05),
                        Colors.pinkAccent.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.purpleAccent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.lock, size: 16, color: Colors.purpleAccent),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              memory['title'].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Colors.purpleAccent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          memory['content'].toString(),
                          style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          DateFormat('MMM d, yyyy • h:mm a').format(memory['createdAt'] as DateTime),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ----------------- ENHANCED MINI GAMES WITH MODERN UI -----------------
class MiniGamesPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const MiniGamesPage({super.key, required this.dataService});

  @override
  State<MiniGamesPage> createState() => _MiniGamesPageState();
}

class _MiniGamesPageState extends State<MiniGamesPage> {
  int _loveScore = 0;
  int _currentQuestion = 0;
  int? _selectedAnswer;
  String _currentGame = 'love_quiz';

  final List<Map<String, dynamic>> _loveQuestions = [
    {
      'question': 'What\'s your partner\'s favorite color?',
      'options': ['Red', 'Blue', 'Green', 'Pink'],
      'correct': 3
    },
    {
      'question': 'Where did you first meet?',
      'options': ['School', 'Work', 'Coffee Shop', 'Through Friends'],
      'correct': 2
    },
    {
      'question': 'What\'s their dream vacation?',
      'options': ['Beach', 'Mountains', 'City', 'Countryside'],
      'correct': 0
    },
  ];

  void _answerQuestion(int answerIndex) {
    setState(() {
      _selectedAnswer = answerIndex;
      if (answerIndex == _loveQuestions[_currentQuestion]['correct']) {
        _loveScore += 10;
      }
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (_currentQuestion < _loveQuestions.length - 1) {
        setState(() {
          _currentQuestion++;
          _selectedAnswer = null;
        });
      } else {
        widget.dataService.addGameScore({
          'game': 'love_quiz',
          'score': _loveScore,
          'maxScore': _loveQuestions.length * 10,
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Love Quiz Completed! Score: $_loveScore/${_loveQuestions.length * 10}'),
            backgroundColor: Colors.pinkAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
  }

  void _resetGame() {
    setState(() {
      _loveScore = 0;
      _currentQuestion = 0;
      _selectedAnswer = null;
    });
  }

  Widget _buildLoveQuiz() {
    if (_currentQuestion >= _loveQuestions.length) {
      return Center(
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.pinkAccent.withOpacity(0.1),
                  Colors.purpleAccent.withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.favorite,
                  size: 80,
                  color: Colors.pinkAccent,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Quiz Completed!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.pinkAccent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your Love Score: $_loveScore/${_loveQuestions.length * 10}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _resetGame,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Play Again', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),

        +++++++
      );
    }

    final question = _loveQuestions[_currentQuestion];

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.pinkAccent.withOpacity(0.05),
              Colors.purpleAccent.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question ${_currentQuestion + 1}/${_loveQuestions.length}',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              question['question'].toString(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.pinkAccent,
              ),
            ),
            const SizedBox(height: 24),
            ...List.generate(question['options'].length, (index) {
              final option = question['options'][index];
              final isCorrect = index == question['correct'];
              final isSelected = _selectedAnswer == index;

              Color backgroundColor = Colors.white;
              Color borderColor = Colors.grey.shade300;
              Color textColor = Colors.black;

              if (_selectedAnswer != null) {
                if (isSelected) {
                  backgroundColor = isCorrect ? Colors.green.shade50 : Colors.red.shade50;
                  borderColor = isCorrect ? Colors.green : Colors.red;
                  textColor = isCorrect ? Colors.green : Colors.red;
                } else if (isCorrect) {
                  backgroundColor = Colors.green.shade50;
                  borderColor = Colors.green;
                  textColor = Colors.green;
                }
              }

              return GestureDetector(
                onTap: _selectedAnswer == null ? () => _answerQuestion(index) : null,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    option.toString(),
                    style: TextStyle(
                      fontSize: 16,
                      color: textColor,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),
            if (_selectedAnswer != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _selectedAnswer == question['correct'] ? Colors.green.shade50 : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _selectedAnswer == question['correct'] ? Colors.green : Colors.red,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedAnswer == question['correct'] ? Icons.check_circle : Icons.error,
                      color: _selectedAnswer == question['correct'] ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _selectedAnswer == question['correct'] ? 'Correct! 🎉' : 'Wrong answer 😢',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _selectedAnswer == question['correct'] ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTriviaGame() {
    return Center(
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blueAccent.withOpacity(0.1),
                Colors.greenAccent.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.quiz,
                size: 80,
                color: Colors.blueAccent,
              ),
              const SizedBox(height: 24),
              const Text(
                'Trivia Game',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Coming Soon!',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'More exciting trivia questions about your relationship are on the way!',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Mini Games',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: Column(
        children: [
          // Game Selection
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.videogame_asset, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Choose a Game',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => setState(() => _currentGame = 'love_quiz'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _currentGame == 'love_quiz' ? Colors.pinkAccent : Colors.grey.shade300,
                          foregroundColor: _currentGame == 'love_quiz' ? Colors.white : Colors.grey.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text('Love Quiz', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => setState(() => _currentGame = 'trivia'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _currentGame == 'trivia' ? Colors.blueAccent : Colors.grey.shade300,
                          foregroundColor: _currentGame == 'trivia' ? Colors.white : Colors.grey.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text('Trivia', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Game Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _currentGame == 'love_quiz' ? _buildLoveQuiz() : _buildTriviaGame(),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED EVENT PLANNER WITH MODERN UI -----------------
class EventPlannerPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const EventPlannerPage({super.key, required this.dataService});

  @override
  State<EventPlannerPage> createState() => _EventPlannerPageState();
}

class _EventPlannerPageState extends State<EventPlannerPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() => _selectedTime = picked);
    }
  }

  void _addEvent() {
    if (_titleController.text.isEmpty) return;

    final eventDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    widget.dataService.addEvent({
      'title': _titleController.text,
      'description': _descriptionController.text,
      'dateTime': eventDateTime,
      'isCompleted': false,
    });

    _titleController.clear();
    _descriptionController.clear();
    setState(() {});
    _showSuccess('Event planned successfully!');
  }

  void _toggleCompletion(int index) {
    setState(() {
      widget.dataService.events[index]['isCompleted'] =
      !(widget.dataService.events[index]['isCompleted'] ?? false);
    });
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.pinkAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _getTimeUntil(DateTime eventDateTime) {
    final now = DateTime.now();
    final difference = eventDateTime.difference(now);

    if (difference.inDays > 0) {
      return '${difference.inDays} days ${difference.inHours % 24} hours';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ${difference.inMinutes % 60} minutes';
    } else {
      return '${difference.inMinutes} minutes';
    }
  }

  Widget _buildEventCard(Map<String, dynamic> event, int index) {
    final eventDateTime = event['dateTime'] as DateTime;
    final now = DateTime.now();
    final isUpcoming = eventDateTime.isAfter(now);
    final timeUntil = _getTimeUntil(eventDateTime);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.pinkAccent.withOpacity(0.05),
              Colors.purpleAccent.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Checkbox(
                value: event['isCompleted'] ?? false,
                onChanged: (_) => _toggleCompletion(index),
                activeColor: Colors.pinkAccent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event['title'].toString(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        decoration: event['isCompleted'] ?? false ? TextDecoration.lineThrough : TextDecoration.none,
                        color: event['isCompleted'] ?? false ? Colors.grey : Colors.black87,
                      ),
                    ),
                    if (event['description'] != null && event['description'].toString().isNotEmpty)
                      Column(
                        children: [
                          const SizedBox(height: 6),
                          Text(
                            event['description'].toString(),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                              decoration: event['isCompleted'] ?? false ? TextDecoration.lineThrough : TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('MMM d, yyyy • h:mm a').format(eventDateTime),
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                    if (isUpcoming && !event['isCompleted'])
                      Column(
                        children: [
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green),
                            ),
                            child: Text(
                              'Starts in $timeUntil',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  // Continuing from where the code left off...

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Event Planner',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: Column(
        children: [
          // Add Event Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.event, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Plan New Event',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Event Title',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    hintText: 'Add event details...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _selectDate,
                        child: AbsorbPointer(
                          child: TextFormField(
                            decoration: InputDecoration(
                              labelText: 'Date',
                              labelStyle: const TextStyle(color: Colors.pinkAccent),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              suffixIcon: Icon(Icons.calendar_today, color: Colors.pinkAccent),
                            ),
                            controller: TextEditingController(
                              text: DateFormat('MMMM d, yyyy').format(_selectedDate),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: _selectTime,
                        child: AbsorbPointer(
                          child: TextFormField(
                            decoration: InputDecoration(
                              labelText: 'Time',
                              labelStyle: const TextStyle(color: Colors.pinkAccent),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              suffixIcon: Icon(Icons.access_time, color: Colors.pinkAccent),
                            ),
                            controller: TextEditingController(
                              text: _selectedTime.format(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addEvent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Add Event', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Events List
          Expanded(
            child: widget.dataService.events.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No events planned yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Plan your first event to get started!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.events.length,
              itemBuilder: (context, index) {
                final event = widget.dataService.events.reversed.toList()[index];
                return _buildEventCard(event, widget.dataService.events.length - 1 - index);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED MATCHES PAGE -----------------
class MatchesPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const MatchesPage({super.key, required this.dataService});

  @override
  State<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends State<MatchesPage> {
  List<Map<String, dynamic>> _matches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() => _isLoading = true);
    try {
      final matches = await widget.dataService.fetchRecommendedMatches();
      setState(() => _matches = matches);
    } catch (e) {
      // Fallback to demo data
      setState(() {
        _matches = [
          {
            'id': '1',
            'name': 'Alex Johnson',
            'age': 28,
            'distance': '0.5 km',
            'interests': ['Music', 'Travel', 'Food'],
            'image': 'assets/images/A1.png',
            'compatibility': 85,
            'isOnline': true,
            'bio': 'Love hiking and trying new restaurants. Looking for meaningful connections.'
          },
          {
            'id': '2',
            'name': 'Sarah Miller',
            'age': 26,
            'distance': '1.2 km',
            'interests': ['Art', 'Reading', 'Yoga'],
            'image': 'assets/images/T1.png',
            'compatibility': 92,
            'isOnline': false,
            'bio': 'Art enthusiast and book lover. Enjoy deep conversations and coffee dates.'
          },
          {
            'id': '3',
            'name': 'Mike Chen',
            'age': 30,
            'distance': '0.8 km',
            'interests': ['Sports', 'Cooking', 'Technology'],
            'image': 'assets/images/H1.png',
            'compatibility': 78,
            'isOnline': true,
            'bio': 'Professional chef and tech geek. Love exploring new cuisines and startups.'
          },
        ];
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _likeMatch(int index) {
    setState(() {
      _matches[index]['isLiked'] = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Liked ${_matches[index]['name']}!'),
        backgroundColor: Colors.pinkAccent,
      ),
    );
  }

  void _dislikeMatch(int index) {
    setState(() {
      _matches.removeAt(index);
    });
  }

  Widget _buildMatchCard(Map<String, dynamic> match, int index) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  image: DecorationImage(
                    image: AssetImage(match['image'] ?? 'assets/images/A1.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.favorite,
                        color: Colors.pinkAccent,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${match['compatibility']}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (match['isOnline'] == true)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Online',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${match['name']}, ${match['age']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      match['distance'],
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  match['bio'],
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: (match['interests'] as List).take(3).map((interest) => Chip(
                    label: Text(
                      interest.toString(),
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: Colors.pink.shade50,
                  )).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _dislikeMatch(index),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade200,
                          foregroundColor: Colors.grey.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Pass'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _likeMatch(index),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pinkAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Like'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Matches',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMatches,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _matches.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 20),
            const Text(
              'No matches yet',
              style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Keep swiping to find your perfect match!',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadMatches,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Refresh Matches'),
            ),
          ],
        ),
      )
          : ListView.builder(
        itemCount: _matches.length,
        itemBuilder: (context, index) => _buildMatchCard(_matches[index], index),
      ),
    );
  }
}

// ----------------- ENHANCED CHAT PAGE -----------------
class ChatPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const ChatPage({super.key, required this.dataService});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final List<Map<String, dynamic>> _conversations = [];
  final TextEditingController _messageController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    setState(() {
      _conversations.addAll([
        {
          'id': '1',
          'name': 'Alex Johnson',
          'lastMessage': 'Hey! How are you doing?',
          'timestamp': DateTime.now().subtract(const Duration(minutes: 5)),
          'unreadCount': 2,
          'image': 'assets/images/A1.png',
          'isOnline': true,
        },
        {
          'id': '2',
          'name': 'Sarah Miller',
          'lastMessage': 'Loved our conversation yesterday!',
          'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
          'unreadCount': 0,
          'image': 'assets/images/T1.png',
          'isOnline': false,
        },
        {
          'id': '3',
          'name': 'Mike Chen',
          'lastMessage': 'Are we still on for coffee?',
          'timestamp': DateTime.now().subtract(const Duration(hours: 1)),
          'unreadCount': 1,
          'image': 'assets/images/H1.png',
          'isOnline': true,
        },
      ]);
      _isLoading = false;
    });
  }

  void _sendMessage(String chatId, String message) {
    if (message.trim().isEmpty) return;

    widget.dataService.addChatMessage({
      'chatId': chatId,
      'message': message,
      'isSent': true,
      'timestamp': DateTime.now(),
    });

    _messageController.clear();
    setState(() {});
  }

  Widget _buildConversationList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      itemCount: _conversations.length,
      itemBuilder: (context, index) {
        final conversation = _conversations[index];
        return ListTile(
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundImage: AssetImage(conversation['image']),
              ),
              if (conversation['isOnline'] == true)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          title: Text(
            conversation['name'],
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            conversation['lastMessage'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatTime(conversation['timestamp']),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              if (conversation['unreadCount'] > 0)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.pinkAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    conversation['unreadCount'].toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          onTap: () {
            _showChatDialog(conversation);
          },
        );
      },
    );
  }

  void _showChatDialog(Map<String, dynamic> conversation) {
    final chatMessages = widget.dataService.chatMessages
        .where((msg) => msg['chatId'] == conversation['id'])
        .toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        content: Container(
          height: 600,
          width: double.maxFinite,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              // Chat Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.pinkAccent,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundImage: AssetImage(conversation['image']),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            conversation['name'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            conversation['isOnline'] ? 'Online' : 'Offline',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Messages
              Expanded(
                child: chatMessages.isEmpty
                    ? const Center(
                  child: Text(
                    'Start a conversation!',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  reverse: true,
                  itemCount: chatMessages.length,
                  itemBuilder: (context, index) {
                    final message = chatMessages.reversed.toList()[index];
                    return _buildMessageBubble(message);
                  },
                ),
              ),

              // Message Input
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: Colors.pinkAccent,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: () => _sendMessage(
                          conversation['id'],
                          _messageController.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isSent = message['isSent'] == true;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isSent ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSent ? Colors.pinkAccent : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              message['message'].toString(),
              style: TextStyle(
                color: isSent ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    return DateFormat('MM/dd').format(timestamp);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Chats',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Implement search functionality
            },
          ),
        ],
      ),
      body: _buildConversationList(),
    );
  }
}

// ----------------- ENHANCED PROFILE PAGE -----------------
class ProfilePage extends StatefulWidget {
  final EnhancedDataService dataService;
  const ProfilePage({super.key, required this.dataService});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              ModalUtils.showSettingsModal(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Header
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.pinkAccent.withOpacity(0.1),
                      Colors.purpleAccent.withOpacity(0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundImage: widget.dataService.userProfile['photos'] != null &&
                          widget.dataService.userProfile['photos'].isNotEmpty
                          ? kIsWeb
                          ? NetworkImage(widget.dataService.userProfile['photos'][0])
                          : FileImage(File(widget.dataService.userProfile['photos'][0])) as ImageProvider
                          : const AssetImage('assets/images/R1.png'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.dataService.userProfile['name'] ?? 'User',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.dataService.userProfile['bio'] ?? 'Add your bio',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildProfileStat('Matches', widget.dataService.matches.length.toString()),
                        _buildProfileStat('Memories', widget.dataService.memories.length.toString()),
                        _buildProfileStat('Events', widget.dataService.events.length.toString()),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Quick Actions
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildActionButton(Icons.edit, 'Edit Profile', () {
                          _showEditProfileDialog();
                        }),
                        _buildActionButton(Icons.photo_library, 'My Memories', () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SharedMemoriesPage(dataService: widget.dataService),
                            ),
                          );
                        }),
                        _buildActionButton(Icons.analytics, 'Insights', () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AnalyticsPage(dataService: widget.dataService),
                            ),
                          );
                        }),
                        _buildActionButton(Icons.workspace_premium, 'Go Premium', () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PremiumPage(dataService: widget.dataService),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Interests
            if (widget.dataService.userProfile['interests'] != null &&
                widget.dataService.userProfile['interests'].isNotEmpty)
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'My Interests',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.pinkAccent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.dataService.userProfile['interests']
                            .map<Widget>((interest) => Chip(
                          label: Text(interest.toString()),
                          backgroundColor: Colors.pink.shade50,
                        ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // Recent Activity
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recent Activity',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildActivityItem('Added new memory', Icons.photo_library, Colors.pinkAccent),
                    _buildActivityItem('Updated profile', Icons.person, Colors.blueAccent),
                    _buildActivityItem('Liked a match', Icons.favorite, Colors.redAccent),
                    _buildActivityItem('Sent a message', Icons.chat, Colors.greenAccent),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.pinkAccent,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.pinkAccent.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.pinkAccent.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.pinkAccent, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.pinkAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(String text, IconData icon, Color color) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        text,
        style: const TextStyle(fontSize: 14),
      ),
      trailing: Text(
        '2h ago',
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      ),
    );
  }

  void _showEditProfileDialog() {
    final TextEditingController nameController = TextEditingController(
        text: widget.dataService.userProfile['name'] ?? '');
    final TextEditingController bioController = TextEditingController(
        text: widget.dataService.userProfile['bio'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: bioController,
              decoration: const InputDecoration(labelText: 'Bio'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.dataService.updateProfile({
                'name': nameController.text,
                'bio': bioController.text,
              });
              setState(() {});
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile updated successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ----------------- ENHANCED JOURNAL PAGE -----------------
class JournalPage extends StatefulWidget {
  final EnhancedDataService dataService;
  const JournalPage({super.key, required this.dataService});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final TextEditingController _entryController = TextEditingController();
  String _selectedCategory = 'personal';

  void _addJournalEntry() {
    if (_entryController.text.isEmpty) return;

    widget.dataService.addJournalEntry({
      'content': _entryController.text,
      'category': _selectedCategory,
    });

    _entryController.clear();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Journal entry added!'),
        backgroundColor: Colors.pinkAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Journal',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Add Entry Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.book, color: Colors.pinkAccent, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'New Journal Entry',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _entryController,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: 'Write your thoughts...',
                    labelStyle: const TextStyle(color: Colors.pinkAccent),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addJournalEntry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text('Add Entry', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),

          // Journal Entries
          Expanded(
            child: widget.dataService.journalEntries.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.book, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No journal entries yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Start writing to capture your thoughts!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: widget.dataService.journalEntries.length,
              itemBuilder: (context, index) {
                final entry = widget.dataService.journalEntries.reversed.toList()[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry['content'].toString(),
                          style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          DateFormat('MMM d, yyyy • h:mm a').format(entry['createdAt'] as DateTime),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}







