class ApiConfig {
  // Staging backend URL
  static const String baseUrl = 'https://staging-backend-d7cdgfa9dzc7b0e4.canadacentral-01.azurewebsites.net/api';
  
  // Development URLs (uncomment as needed):
  // static const String baseUrl = 'http://10.0.2.2:3001/api'; // Android emulator -> host localhost
  // static const String baseUrl = 'http://localhost:3001/api'; // iOS simulator
  // static const String baseUrl = 'https://test-backend-1-e4gxaehhg2ggepeb.canadacentral-01.azurewebsites.net/api'; // Old test backend
  
  // API Endpoints - all participant-based (public, no auth required)
  static String participant(String id) => '$baseUrl/trading/participant/$id';
  static String participantMatches(String participantId) => '$baseUrl/trading/participant/$participantId/matches';
  static String participantSchedule(String participantId) => '$baseUrl/trading/participant/$participantId/schedule';
  static String meetingResponse(String meetingId) => 
      '$baseUrl/trading/meetings/$meetingId/respond';
  static String updateProfile(String poolId, String participantId) => 
      '$baseUrl/trading/pools/$poolId/participants/$participantId';
  static String meetingRecording(String meetingId) => 
      '$baseUrl/trading/meetings/$meetingId/recording';
  
  // AI Query endpoint for participant
  static String aiQuery(String poolId, String participantId) =>
      '$baseUrl/trading/pools/$poolId/queries/participant/$participantId/query';
}

