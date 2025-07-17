import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'dart:io';
import '../models/chat.dart';

/// Local SQLite database for persistent chat storage
/// Works like WhatsApp/Instagram/Telegram - chats stay permanently on device
class LocalChatDatabase {
  static Database? _database;
  static const String _databaseName = 'local_chats.db';
  static const int _databaseVersion = 1;

  // Table names
  static const String _meetChatsTable = 'meet_chats';
  static const String _directMessagesTable = 'direct_messages';
  static const String _messagesTable = 'messages';
  static const String _messageReactionsTable = 'message_reactions';

  /// Get database instance (singleton pattern)
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize the database with all required tables
  Future<Database> _initDatabase() async {
    try {
      print('LocalChatDatabase: Starting database initialization...');
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, _databaseName);
      print('LocalChatDatabase: Database path: $path');

      final db = await openDatabase(
        path,
        version: _databaseVersion,
        onCreate: _createTables,
        onUpgrade: _onUpgrade,
      );
      
      print('LocalChatDatabase: Database opened successfully');
      return db;
    } catch (e) {
      print('LocalChatDatabase: Initialization error: $e');
      rethrow;
    }
  }

  /// Create all tables needed for local chat storage
  Future<void> _createTables(Database db, int version) async {
    try {
      print('LocalChatDatabase: Creating tables...');
      
      // Meet chats table
      print('LocalChatDatabase: Creating meet_chats table...');
      await db.execute('''
        CREATE TABLE $_meetChatsTable (
          id TEXT PRIMARY KEY,
          meet_id TEXT NOT NULL,
          meet_title TEXT NOT NULL,
          meet_type TEXT NOT NULL,
          last_message TEXT NOT NULL,
          last_message_time INTEGER NOT NULL,
          unread_count INTEGER DEFAULT 0,
          participant_ids TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');

      // Direct messages table
      print('LocalChatDatabase: Creating direct_messages table...');
      await db.execute('''
        CREATE TABLE $_directMessagesTable (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL,
          user_name TEXT NOT NULL,
          user_photo TEXT,
          last_message TEXT NOT NULL,
          last_message_time INTEGER NOT NULL,
          unread_count INTEGER DEFAULT 0,
          online BOOLEAN DEFAULT FALSE,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');

      // Messages table (for storing actual message content)
      print('LocalChatDatabase: Creating messages table...');
      await db.execute('''
        CREATE TABLE $_messagesTable (
          id TEXT PRIMARY KEY,
          chat_id TEXT NOT NULL,
          sender_id TEXT NOT NULL,
          sender_name TEXT NOT NULL,
          sender_photo TEXT,
          message TEXT NOT NULL,
          timestamp INTEGER NOT NULL,
          is_read BOOLEAN DEFAULT FALSE,
          message_type TEXT DEFAULT 'text',
          created_at INTEGER NOT NULL,
          FOREIGN KEY (chat_id) REFERENCES $_meetChatsTable (id)
        )
      ''');

      // Message reactions table
      print('LocalChatDatabase: Creating message_reactions table...');
      await db.execute('''
        CREATE TABLE $_messageReactionsTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          message_id TEXT NOT NULL,
          user_id TEXT NOT NULL,
          user_name TEXT NOT NULL,
          emoji TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          FOREIGN KEY (message_id) REFERENCES $_messagesTable (id),
          UNIQUE(message_id, user_id, emoji)
        )
      ''');

      // Create indexes for better performance
      print('LocalChatDatabase: Creating database indexes...');
      await db.execute('CREATE INDEX idx_meet_chats_last_message_time ON $_meetChatsTable (last_message_time DESC)');
      await db.execute('CREATE INDEX idx_direct_messages_last_message_time ON $_directMessagesTable (last_message_time DESC)');
      await db.execute('CREATE INDEX idx_messages_chat_id ON $_messagesTable (chat_id)');
      await db.execute('CREATE INDEX idx_messages_timestamp ON $_messagesTable (timestamp DESC)');
      await db.execute('CREATE INDEX idx_reactions_message_id ON $_messageReactionsTable (message_id)');
      
      print('LocalChatDatabase: All tables and indexes created successfully');
    } catch (e) {
      print('LocalChatDatabase: Error creating tables: $e');
      rethrow;
    }
  }

  /// Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle future schema changes here
    if (oldVersion < newVersion) {
      // Add migration logic when needed
    }
  }

  // ===== MEET CHATS OPERATIONS =====

  /// Store meet chats permanently (like WhatsApp)
  Future<void> storeMeetChats(List<Chat> chats) async {
    final db = await database;
    final batch = db.batch();

    for (final chat in chats) {
      batch.insert(
        _meetChatsTable,
        {
          'id': chat.id,
          'meet_id': chat.meetId,
          'meet_title': chat.meetTitle,
          'meet_type': chat.meetType,
          'last_message': chat.lastMessage,
          'last_message_time': chat.lastMessageTime.millisecondsSinceEpoch,
          'unread_count': chat.unreadCount,
          'participant_ids': jsonEncode(chat.participantIds),
          'created_at': DateTime.now().millisecondsSinceEpoch,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
    print('Stored ${chats.length} meet chats locally');
  }

  /// Get all stored meet chats (persisted like WhatsApp)
  Future<List<Chat>> getStoredMeetChats() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _meetChatsTable,
      orderBy: 'last_message_time DESC',
    );

    return maps.map((map) {
      return Chat(
        id: map['id'],
        meetId: map['meet_id'],
        meetTitle: map['meet_title'],
        meetType: map['meet_type'],
        lastMessage: map['last_message'],
        lastMessageTime: DateTime.fromMillisecondsSinceEpoch(map['last_message_time']),
        unreadCount: map['unread_count'],
        participantIds: List<String>.from(jsonDecode(map['participant_ids'])),
      );
    }).toList();
  }

  /// Update a specific meet chat
  Future<void> updateMeetChat(Chat chat) async {
    final db = await database;
    await db.update(
      _meetChatsTable,
      {
        'meet_title': chat.meetTitle,
        'meet_type': chat.meetType,
        'last_message': chat.lastMessage,
        'last_message_time': chat.lastMessageTime.millisecondsSinceEpoch,
        'unread_count': chat.unreadCount,
        'participant_ids': jsonEncode(chat.participantIds),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [chat.id],
    );
  }

  // ===== DIRECT MESSAGES OPERATIONS =====

  /// Store direct messages permanently
  Future<void> storeDirectMessages(List<DirectMessage> messages) async {
    final db = await database;
    final batch = db.batch();

    for (final message in messages) {
      batch.insert(
        _directMessagesTable,
        {
          'id': message.id,
          'user_id': message.userId,
          'user_name': message.userName,
          'user_photo': message.userPhoto,
          'last_message': message.lastMessage,
          'last_message_time': message.lastMessageTime.millisecondsSinceEpoch,
          'unread_count': message.unreadCount,
          'online': message.online ? 1 : 0,
          'created_at': DateTime.now().millisecondsSinceEpoch,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
    print('Stored ${messages.length} direct messages locally');
  }

  /// Get all stored direct messages
  Future<List<DirectMessage>> getStoredDirectMessages() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _directMessagesTable,
      orderBy: 'last_message_time DESC',
    );

    return maps.map((map) {
      return DirectMessage(
        id: map['id'],
        userId: map['user_id'],
        userName: map['user_name'],
        userPhoto: map['user_photo'] ?? '',
        lastMessage: map['last_message'],
        lastMessageTime: DateTime.fromMillisecondsSinceEpoch(map['last_message_time']),
        unreadCount: map['unread_count'],
        online: map['online'] == 1,
      );
    }).toList();
  }

  // ===== MESSAGE OPERATIONS =====

  /// Store messages permanently for a chat
  Future<void> storeMessages(String chatId, List<Message> messages) async {
    final db = await database;
    final batch = db.batch();

    for (final message in messages) {
      batch.insert(
        _messagesTable,
        {
          'id': message.id,
          'chat_id': chatId,
          'sender_id': message.senderId,
          'sender_name': message.senderName,
          'sender_photo': message.senderPhoto,
          'message': message.text,
          'timestamp': message.timestamp.millisecondsSinceEpoch,
          'is_read': message.isRead ? 1 : 0,
          'message_type': 'text',
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Get stored messages for a chat
  Future<List<Message>> getStoredMessages(String chatId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _messagesTable,
      where: 'chat_id = ?',
      whereArgs: [chatId],
      orderBy: 'timestamp ASC',
    );

    return maps.map((map) {
      return Message(
        id: map['id'],
        chatId: map['chat_id'],
        senderId: map['sender_id'],
        senderName: map['sender_name'],
        senderPhoto: map['sender_photo'] ?? '',
        text: map['message'],
        timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
        isRead: map['is_read'] == 1,
      );
    }).toList();
  }

  // ===== UTILITY OPERATIONS =====

  /// Mark chat as read (update unread count)
  Future<void> markChatAsRead(String chatId, {bool isDirectMessage = false}) async {
    final db = await database;
    final table = isDirectMessage ? _directMessagesTable : _meetChatsTable;
    
    await db.update(
      table,
      {
        'unread_count': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [chatId],
    );
  }

  /// Get total unread count across all chats
  Future<int> getTotalUnreadCount() async {
    final db = await database;
    
    final meetChatsResult = await db.rawQuery(
      'SELECT SUM(unread_count) as total FROM $_meetChatsTable'
    );
    final directMessagesResult = await db.rawQuery(
      'SELECT SUM(unread_count) as total FROM $_directMessagesTable'
    );
    
    final meetChatsTotal = meetChatsResult.first['total'] as int? ?? 0;
    final directMessagesTotal = directMessagesResult.first['total'] as int? ?? 0;
    
    return meetChatsTotal + directMessagesTotal;
  }

  /// Delete a chat permanently
  Future<void> deleteChat(String chatId, {bool isDirectMessage = false}) async {
    final db = await database;
    final table = isDirectMessage ? _directMessagesTable : _meetChatsTable;
    
    final batch = db.batch();
    
    // Delete the chat
    batch.delete(table, where: 'id = ?', whereArgs: [chatId]);
    
    // Delete associated messages
    batch.delete(_messagesTable, where: 'chat_id = ?', whereArgs: [chatId]);
    
    // Delete associated reactions
    batch.delete(_messageReactionsTable, where: 'message_id IN (SELECT id FROM $_messagesTable WHERE chat_id = ?)', whereArgs: [chatId]);
    
    await batch.commit(noResult: true);
  }

  /// Clear all stored data (use carefully)
  Future<void> clearAllData() async {
    final db = await database;
    final batch = db.batch();
    
    batch.delete(_meetChatsTable);
    batch.delete(_directMessagesTable);
    batch.delete(_messagesTable);
    batch.delete(_messageReactionsTable);
    
    await batch.commit(noResult: true);
    print('Cleared all local chat data');
  }

  /// Get database size in MB
  Future<double> getDatabaseSize() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _databaseName);
    final file = await File(path).stat();
    return file.size / (1024 * 1024); // Convert to MB
  }

  /// Close database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
