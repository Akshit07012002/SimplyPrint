class FirebaseConstants {
  // Collection names
  static const String usersCollection = 'users';
  static const String stickersCollection = 'stickers';
  static const String warehousesCollection = 'warehouses';
  static const String analyticsCollection = 'analytics';
  
  // User roles
  static const String adminRole = 'admin';
  static const String employeeRole = 'employee';
  
  // Sticker status
  static const String stickerStatusGenerated = 'generated';
  static const String stickerStatusPrinted = 'printed';
  static const String stickerStatusCancelled = 'cancelled';
  
  // Batch operations
  static const int maxBatchSize = 500;
  static const int maxRetries = 3;
}
