import 'package:flutter/foundation.dart';

/// Reactive in-memory mock database singleton used when `AppConfig.useMockData`
/// is `true`.
///
/// Pre-seeds demo accounts for Borrower & Library Owner roles and holds
/// reactive stores for upcoming features (Books, Categories, Orders,
/// Favorites, Notifications, Reports).
class MockDatabase {
  MockDatabase._internal();

  static final MockDatabase instance = MockDatabase._internal();

  /// Registered mock user accounts including credentials (`password` field is
  /// used strictly inside [MockAuthRepository]).
  final ValueNotifier<List<Map<String, dynamic>>> users =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Active signed-in mock user profile (null when signed out).
  final ValueNotifier<Map<String, dynamic>?> currentUser =
      ValueNotifier<Map<String, dynamic>?>(null);

  /// Mock book catalog store.
  final ValueNotifier<List<Map<String, dynamic>>> books =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Mock categories store.
  final ValueNotifier<List<Map<String, dynamic>>> categories =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Mock borrowing orders store.
  final ValueNotifier<List<Map<String, dynamic>>> orders =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Mock favorite book IDs for the current session.
  final ValueNotifier<Set<int>> favoriteBookIds = ValueNotifier<Set<int>>({});

  /// Mock library notifications store.
  final ValueNotifier<List<Map<String, dynamic>>> notifications =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Mock report summary metrics.
  final ValueNotifier<Map<String, dynamic>> reportSummary =
      ValueNotifier<Map<String, dynamic>>({});

  bool _seeded = false;

  /// Populates baseline demo accounts, categories, books, and favorites once;
  /// safe to invoke repeatedly.
  void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;

    users.value = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 1,
        'name': 'أحمد القارئ / Ahmad Reader',
        'phone': '0911111111',
        'password': 'password123',
        'role': 'borrower',
        'location': 'دمشق - المزة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'avatar_url': null,
        'created_at': DateTime(2026, 1, 15).toIso8601String(),
      },
      <String, dynamic>{
        'id': 2,
        'name': 'مكتبة كتابي / Kitabi Library',
        'phone': '0922222222',
        'password': 'password123',
        'role': 'owner',
        'location': 'دمشق - البرامكة',
        'latitude': 33.5104,
        'longitude': 36.2896,
        'payment_info': 'حساب المكتبة',
        'avatar_url': null,
        'created_at': DateTime(2025, 11, 1).toIso8601String(),
      },
    ];

    const categoryDefinitions = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 1,
        'name_ar': 'الأدب',
        'name_en': 'Literature',
        'icon_key': 'book_open',
      },
      <String, dynamic>{
        'id': 2,
        'name_ar': 'البرمجة والتقنية',
        'name_en': 'Programming & Tech',
        'icon_key': 'code',
      },
      <String, dynamic>{
        'id': 3,
        'name_ar': 'التاريخ',
        'name_en': 'History',
        'icon_key': 'hourglass',
      },
      <String, dynamic>{
        'id': 4,
        'name_ar': 'تطوير الذات',
        'name_en': 'Self-Development',
        'icon_key': 'sparkle',
      },
      <String, dynamic>{
        'id': 5,
        'name_ar': 'الفلسفة',
        'name_en': 'Philosophy',
        'icon_key': 'compass',
      },
      <String, dynamic>{
        'id': 6,
        'name_ar': 'العلوم',
        'name_en': 'Science',
        'icon_key': 'atom',
      },
    ];

    final categoryById = <int, Map<String, dynamic>>{
      for (final category in categoryDefinitions)
        category['id'] as int: category,
    };

    Map<String, dynamic> buildBook({
      required int id,
      required String title,
      required String author,
      required int categoryId,
      required int availableQuantity,
      required double price,
      required String description,
      String? coverUrl,
    }) {
      final category = categoryById[categoryId]!;
      return <String, dynamic>{
        'id': id,
        'title': title,
        'author': author,
        'category_id': categoryId,
        'category_name_ar': category['name_ar'],
        'category_name_en': category['name_en'],
        'available_quantity': availableQuantity,
        'price': price,
        'description': description,
        'cover_url': coverUrl,
        'owner_id': 2,
      };
    }

    final seededBooks = <Map<String, dynamic>>[
      buildBook(
        id: 1,
        title: 'قواعد العشق الأربعون',
        author: 'إليف شافاق (Elif Shafak)',
        categoryId: 1,
        availableQuantity: 5,
        price: 5.50,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780143119609-L.jpg',
        description:
            'رواية أدبية آسرة تنسج خيوطها بين زمنين متباعدين؛ قصة إيلا في العصر الحديث ورحلة جلال الدين الرومي وشمس التبريزي في القرن الثالث عشر. تستكشف الرواية معاني الحب الإلهي والتحول الروحي واكتشاف الذات عبر أربعين قاعدة مضيئة.',
      ),
      buildBook(
        id: 2,
        title: 'Clean Code: A Handbook of Agile Software Craftsmanship',
        author: 'Robert C. Martin',
        categoryId: 2,
        availableQuantity: 4,
        price: 8.50,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780132350884-L.jpg',
        description:
            'An essential software engineering guide on writing readable, maintainable, and testable code. Packed with practical heuristics, refactoring case studies, and principles that elevate everyday coding into disciplined software craftsmanship.',
      ),
      buildBook(
        id: 3,
        title: 'مقدمة ابن خلدون',
        author: 'عبد الرحمن بن خلدون',
        categoryId: 3,
        availableQuantity: 3,
        price: 6.00,
        coverUrl: null,
        description:
            'من أعظم المؤلفات التأسيسية في فلسفة التاريخ وعلم الاجتماع العمراني. يدرس ابن خلدون في هذا السفر الخالد قوانين نشوء الدول وازدهارها وأفولها، مع تحليل معمّق للعصبية والاقتصاد والعلوم والمعارف الإنسانية.',
      ),
      buildBook(
        id: 4,
        title: 'Atomic Habits',
        author: 'James Clear',
        categoryId: 4,
        availableQuantity: 7,
        price: 6.50,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-L.jpg',
        description:
            'A practical, science-backed framework for building good habits, breaking bad ones, and mastering the tiny daily behaviors that compound into remarkable long-term results. Clear explains how identity, environment design, and four simple laws shape sustainable personal growth.',
      ),
      buildBook(
        id: 5,
        title: 'Designing Data-Intensive Applications',
        author: 'Martin Kleppmann',
        categoryId: 2,
        availableQuantity: 0,
        price: 9.50,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9781449373320-L.jpg',
        description:
            'A deep, authoritative exploration of the architecture behind reliable, scalable, and maintainable distributed data systems. Covers replication, partitioning, consensus algorithms, batch processing, and stream architectures with crystal-clear diagrams.',
      ),
      buildBook(
        id: 6,
        title: 'أولاد حارتنا',
        author: 'نجيب محفوظ',
        categoryId: 1,
        availableQuantity: 2,
        price: 4.50,
        coverUrl: null,
        description:
            'ملحمة روائية رمزية تتناول صراع الإنسان الأبدي مع العدالة والحرية والسلطة عبر حكايات حارة مصرية عريقة. يوظف نجيب محفوظ السرد الشعبي والرمزية الفلسفية لتقديم قراءة عميقة لتاريخ الإنسانية.',
      ),
      buildBook(
        id: 7,
        title: '1984',
        author: 'George Orwell',
        categoryId: 1,
        availableQuantity: 6,
        price: 4.00,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780451524935-L.jpg',
        description:
            'George Orwell’s haunting dystopian masterpiece about surveillance, linguistic control, and individual conscience under a totalitarian regime. Following Winston Smith’s quiet rebellion, it remains one of the most urgent literary warnings of the modern era.',
      ),
      buildBook(
        id: 8,
        title: 'The Pragmatic Programmer',
        author: 'David Thomas & Andrew Hunt',
        categoryId: 2,
        availableQuantity: 3,
        price: 8.00,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780135957059-L.jpg',
        description:
            'From career responsibility to architectural flexibility, this timeless engineering classic teaches developers how to think critically and adapt quickly. Filled with memorable maxims and real-world anecdotes for building resilient software.',
      ),
      buildBook(
        id: 9,
        title: 'Sapiens: A Brief History of Humankind',
        author: 'Yuval Noah Harari',
        categoryId: 3,
        availableQuantity: 4,
        price: 7.00,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062316097-L.jpg',
        description:
            'An ambitious, thought-provoking sweep across human history from the Cognitive and Agricultural Revolutions to modern global civilization. Harari weaves biology, anthropology, and economics to ask how shared myths shaped our world.',
      ),
      buildBook(
        id: 10,
        title: 'دمشق في مرآة التاريخ',
        author: 'د. سامي الموصلي',
        categoryId: 3,
        availableQuantity: 0,
        price: 5.00,
        coverUrl: null,
        description:
            'رحلة تاريخية موثقة في ذاكرة أقدم عاصمة مأهولة في التاريخ، تستعرض ملامح دمشق العمرانية والثقافية عبر الحقب المتعاقبة. يسلط الكتاب الضوء على المدارس والأسواق والبيوت الدمشقية ودورها في صياغة الهوية الثقافية.',
      ),
      buildBook(
        id: 11,
        title: 'الفن والحياة',
        author: 'د. زكي نجيب محمود',
        categoryId: 4,
        availableQuantity: 4,
        price: 4.25,
        coverUrl: null,
        description:
            'تأملات فكرية وجمالية تبحث في أثر الفنون والذوق الرفيع في تهذيب الوجدان وبناء شخصية الإنسان المعاصر. يجمع الكتاب بين دقة التحليل الفلسفي وعذوبة الأسلوب الأدبي ليقرّب الجمال إلى الحياة اليومية.',
      ),
      buildBook(
        id: 12,
        title: 'رسالة في الفلسفة الأولى',
        author: 'أبو يوسف يعقوب الكندي',
        categoryId: 5,
        availableQuantity: 2,
        price: 3.50,
        coverUrl: null,
        description:
            'نص تأسيسي بارز في التراث الفلسفي العربي يناقش العلاقة بين العقل والحكمة والسعي إلى الحقيقة أياً كان مصدرها. يضع الكندي في هذه الرسالة اللبنات الأولى للبحث الميتافيزيقي ومنهجية الاستدلال المنطقي.',
      ),
      buildBook(
        id: 13,
        title: 'Meditations',
        author: 'Marcus Aurelius',
        categoryId: 5,
        availableQuantity: 5,
        price: 3.75,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780140449334-L.jpg',
        description:
            'The private philosophical journals of Roman Emperor Marcus Aurelius, offering timeless Stoic reflections on duty, resilience, and inner calm. Written as personal reminders rather than for publication, every passage speaks directly to modern challenges.',
      ),
      buildBook(
        id: 14,
        title: 'رحلة إلى النجوم: أسرار الكون والفضاء',
        author: 'د. نضال قسوم',
        categoryId: 6,
        availableQuantity: 3,
        price: 6.25,
        coverUrl: null,
        description:
            'مقدمة علمية مبسطة وشيّقة إلى عالم الفلك والفيزياء الكونية، تشرح كيف تتولد النجوم وتتشكل المجرات وما تكشفه التلسكوبات الحديثة. يقدم الكتاب رؤية متوازنة تجمع بين المتعة المعرفية والدقة العلمية.',
      ),
      buildBook(
        id: 15,
        title: 'A Brief History of Time',
        author: 'Stephen Hawking',
        categoryId: 6,
        availableQuantity: 1,
        price: 7.50,
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780553380163-L.jpg',
        description:
            'Stephen Hawking’s landmark journey through cosmology, black holes, the Big Bang, and the nature of space and time. Written in accessible prose for curious readers, it turns the deepest mysteries of physics into an unforgettable narrative.',
      ),
    ];

    books.value = seededBooks;
    categories.value = categoryDefinitions.map((category) {
      final categoryId = category['id'] as int;
      final count = seededBooks
          .where((book) => book['category_id'] == categoryId)
          .length;
      return <String, dynamic>{
        ...category,
        'books_count': count,
      };
    }).toList();
    favoriteBookIds.value = <int>{1, 4};

    final now = DateTime.now();
    String dateOnly(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    orders.value = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 1,
        'order_number': 'KTB-1001',
        'borrower_id': 1,
        'borrower_name': 'أحمد القارئ / Ahmad Reader',
        'borrower_phone': '0911111111',
        'location': 'دمشق - المزة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'status': 'preparing',
        'payment_status': 'unpaid',
        'stock_deducted': false,
        'total_price': 12.00,
        'created_at': now.subtract(const Duration(hours: 4)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'book_id': 1,
            'book_title': 'قواعد العشق الأربعون',
            'book_author': 'إليف شافاق (Elif Shafak)',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780143119609-L.jpg',
            'quantity': 1,
            'unit_price': 5.50,
            'return_date': dateOnly(now.add(const Duration(days: 6))),
          },
          <String, dynamic>{
            'id': 2,
            'book_id': 4,
            'book_title': 'Atomic Habits',
            'book_author': 'James Clear',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780735211292-L.jpg',
            'quantity': 1,
            'unit_price': 6.50,
            'return_date': dateOnly(now.add(const Duration(days: 10))),
          },
        ],
      },
      <String, dynamic>{
        'id': 2,
        'order_number': 'KTB-1002',
        'borrower_id': 1,
        'borrower_name': 'أحمد القارئ / Ahmad Reader',
        'borrower_phone': '0911111111',
        'location': 'دمشق - المزة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'status': 'sent',
        'payment_status': 'paid',
        'stock_deducted': true,
        'total_price': 8.50,
        'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 3,
            'book_id': 2,
            'book_title':
                'Clean Code: A Handbook of Agile Software Craftsmanship',
            'book_author': 'Robert C. Martin',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780132350884-L.jpg',
            'quantity': 1,
            'unit_price': 8.50,
            'return_date': dateOnly(now.add(const Duration(days: 5))),
          },
        ],
      },
      <String, dynamic>{
        'id': 3,
        'order_number': 'KTB-1003',
        'borrower_id': 1,
        'borrower_name': 'أحمد القارئ / Ahmad Reader',
        'borrower_phone': '0911111111',
        'location': 'دمشق - المزة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'status': 'received',
        'payment_status': 'paid',
        'stock_deducted': true,
        'total_price': 4.00,
        'created_at': now.subtract(const Duration(days: 12)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 4,
            'book_id': 7,
            'book_title': '1984',
            'book_author': 'George Orwell',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780451524935-L.jpg',
            'quantity': 1,
            'unit_price': 4.00,
            'return_date': dateOnly(now.subtract(const Duration(days: 4))),
          },
        ],
      },
      <String, dynamic>{
        'id': 4,
        'order_number': 'KTB-1004',
        'borrower_id': 3,
        'borrower_name': 'سارة المنصور / Sara Al-Mansoor',
        'borrower_phone': '0933445566',
        'location': 'دمشق - المالكي',
        'payment_info': 'شام كاش / ShamCash (#8841)',
        'status': 'preparing',
        'payment_status': 'paid',
        'stock_deducted': false,
        'total_price': 6.00,
        'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 5,
            'book_id': 3,
            'book_title': 'مقدمة ابن خلدون',
            'book_author': 'عبد الرحمن بن خلدون',
            'book_cover_url': null,
            'quantity': 1,
            'unit_price': 6.00,
            'return_date': dateOnly(now.add(const Duration(days: 8))),
          },
        ],
      },
      <String, dynamic>{
        'id': 5,
        'order_number': 'KTB-1005',
        'borrower_id': 4,
        'borrower_name': 'عمر الحسن / Omar Al-Hassan',
        'borrower_phone': '0944556677',
        'location': 'دمشق - أبو رمانة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'status': 'sent',
        'payment_status': 'unpaid',
        'stock_deducted': true,
        'total_price': 15.50,
        'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 6,
            'book_id': 8,
            'book_title': 'The Pragmatic Programmer',
            'book_author': 'David Thomas & Andrew Hunt',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780135957059-L.jpg',
            'quantity': 1,
            'unit_price': 8.00,
            'return_date': dateOnly(now.add(const Duration(days: 4))),
          },
          <String, dynamic>{
            'id': 7,
            'book_id': 15,
            'book_title': 'A Brief History of Time',
            'book_author': 'Stephen Hawking',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780553380163-L.jpg',
            'quantity': 1,
            'unit_price': 7.50,
            'return_date': dateOnly(now.add(const Duration(days: 9))),
          },
        ],
      },
      <String, dynamic>{
        'id': 6,
        'order_number': 'KTB-1006',
        'borrower_id': 1,
        'borrower_name': 'أحمد القارئ / Ahmad Reader',
        'borrower_phone': '0911111111',
        'location': 'دمشق - المزة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'status': 'received',
        'payment_status': 'paid',
        'stock_deducted': true,
        'total_price': 10.75,
        'created_at': now.subtract(const Duration(days: 38)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 8,
            'book_id': 6,
            'book_title': 'أولاد حارتنا',
            'book_author': 'نجيب محفوظ',
            'book_cover_url': null,
            'quantity': 1,
            'unit_price': 4.50,
            'return_date': dateOnly(now.subtract(const Duration(days: 28))),
          },
          <String, dynamic>{
            'id': 9,
            'book_id': 14,
            'book_title': 'رحلة إلى النجوم: أسرار الكون والفضاء',
            'book_author': 'د. نضال قسوم',
            'book_cover_url': null,
            'quantity': 1,
            'unit_price': 6.25,
            'return_date': dateOnly(now.subtract(const Duration(days: 25))),
          },
        ],
      },
      <String, dynamic>{
        'id': 7,
        'order_number': 'KTB-1007',
        'borrower_id': 3,
        'borrower_name': 'سارة المنصور / Sara Al-Mansoor',
        'borrower_phone': '0933445566',
        'location': 'دمشق - المالكي',
        'payment_info': 'شام كاش / ShamCash (#8841)',
        'status': 'received',
        'payment_status': 'paid',
        'stock_deducted': true,
        'total_price': 18.25,
        'created_at': now.subtract(const Duration(days: 22)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 10,
            'book_id': 9,
            'book_title': 'Sapiens: A Brief History of Humankind',
            'book_author': 'Yuval Noah Harari',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780062316097-L.jpg',
            'quantity': 2,
            'unit_price': 7.00,
            'return_date': dateOnly(now.subtract(const Duration(days: 10))),
          },
          <String, dynamic>{
            'id': 11,
            'book_id': 11,
            'book_title': 'الفن والحياة',
            'book_author': 'د. زكي نجيب محمود',
            'book_cover_url': null,
            'quantity': 1,
            'unit_price': 4.25,
            'return_date': dateOnly(now.subtract(const Duration(days: 12))),
          },
        ],
      },
      <String, dynamic>{
        'id': 8,
        'order_number': 'KTB-1008',
        'borrower_id': 4,
        'borrower_name': 'عمر الحسن / Omar Al-Hassan',
        'borrower_phone': '0944556677',
        'location': 'دمشق - أبو رمانة',
        'payment_info': 'الدفع عند الاستلام / Cash on Delivery',
        'status': 'received',
        'payment_status': 'paid',
        'stock_deducted': true,
        'total_price': 7.25,
        'created_at': now.subtract(const Duration(days: 48)).toIso8601String(),
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 12,
            'book_id': 12,
            'book_title': 'رسالة في الفلسفة الأولى',
            'book_author': 'أبو يوسف يعقوب الكندي',
            'book_cover_url': null,
            'quantity': 1,
            'unit_price': 3.50,
            'return_date': dateOnly(now.subtract(const Duration(days: 35))),
          },
          <String, dynamic>{
            'id': 13,
            'book_id': 13,
            'book_title': 'Meditations',
            'book_author': 'Marcus Aurelius',
            'book_cover_url':
                'https://covers.openlibrary.org/b/isbn/9780140449334-L.jpg',
            'quantity': 1,
            'unit_price': 3.75,
            'return_date': dateOnly(now.subtract(const Duration(days: 33))),
          },
        ],
      },
    ];

    notifications.value = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 1,
        'target_role': 'owner',
        'type': 'new_order',
        'title_ar': 'طلب استعارة جديد • KTB-1004',
        'title_en': 'New Borrowing Order • KTB-1004',
        'body_ar': 'قدّمت سارة المنصور طلبًا لاستعارة 1 كتاب.',
        'body_en': 'Sara Al-Mansoor submitted a borrowing request for 1 book.',
        'related_order_id': 4,
        'remaining_days': null,
        'is_read': false,
        'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
      <String, dynamic>{
        'id': 2,
        'target_role': 'owner',
        'type': 'new_order',
        'title_ar': 'طلب استعارة جديد • KTB-1005',
        'title_en': 'New Borrowing Order • KTB-1005',
        'body_ar': 'قدّم عمر الحسن طلبًا لاستعارة 2 كتاب.',
        'body_en': 'Omar Al-Hassan submitted a borrowing request for 2 books.',
        'related_order_id': 5,
        'remaining_days': null,
        'is_read': true,
        'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
      <String, dynamic>{
        'id': 3,
        'target_role': 'borrower',
        'type': 'order_status_changed',
        'title_ar': 'تم إرسال طلبك KTB-1002',
        'title_en': 'Order KTB-1002 Dispatched',
        'body_ar':
            'طلبك الآن في طريقه إليك. يرجى متابعة مواعيد الإرجاع المحددة.',
        'body_en':
            'Your borrowing order has been sent. Check your upcoming return schedule.',
        'related_order_id': 2,
        'remaining_days': null,
        'is_read': true,
        'created_at': now
            .subtract(const Duration(days: 1, hours: 6))
            .toIso8601String(),
      },
    ];
    syncBorrowerReturnReminders(borrowerId: 1);
  }

  /// Inserts a new unread [new_order] alert for the Library Owner when a
  /// borrower submits a fresh borrowing request.
  void addOwnerNewOrderNotification({
    required int orderId,
    required String orderNumber,
    required String borrowerName,
    required int totalBooksCount,
  }) {
    ensureSeeded();
    final nextId = _nextNotificationId();
    final booksAr = totalBooksCount == 1
        ? 'كتاب واحد'
        : '$totalBooksCount كتب';
    final booksEn = totalBooksCount == 1
        ? '1 book'
        : '$totalBooksCount books';

    final entry = <String, dynamic>{
      'id': nextId,
      'target_role': 'owner',
      'type': 'new_order',
      'title_ar': 'طلب استعارة جديد • $orderNumber',
      'title_en': 'New Borrowing Order • $orderNumber',
      'body_ar': 'قدّم $borrowerName طلب استعارة ($booksAr).',
      'body_en': '$borrowerName placed a borrowing request ($booksEn).',
      'related_order_id': orderId,
      'remaining_days': null,
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    };

    notifications.value = <Map<String, dynamic>>[entry, ...notifications.value];
  }

  /// Inserts an [order_status_changed] notification for the Borrower.
  void addOrderStatusChangedNotification({
    required int orderId,
    required String orderNumber,
    required String statusApi,
  }) {
    ensureSeeded();
    final nextId = _nextNotificationId();
    final (String statusAr, String statusEn) = switch (statusApi) {
      'sent' => ('تم الإرسال', 'Sent'),
      'received' => ('مستلمة', 'Received'),
      _ => ('قيد التحضير', 'Preparing'),
    };

    final entry = <String, dynamic>{
      'id': nextId,
      'target_role': 'borrower',
      'type': 'order_status_changed',
      'title_ar': 'تحديث حالة الطلب $orderNumber',
      'title_en': 'Order $orderNumber Updated',
      'body_ar': 'أصبحت حالة طلبك الآن «$statusAr».',
      'body_en': 'Your borrowing order is now "$statusEn".',
      'related_order_id': orderId,
      'remaining_days': null,
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    };

    notifications.value = <Map<String, dynamic>>[entry, ...notifications.value];
  }

  /// Dynamically scans active orders (`preparing` / `sent`) for [borrowerId]
  /// and synchronizes accurate return-deadline reminders (preserving `is_read`
  /// for unchanged reminders). Returns newly created unread reminder records.
  List<Map<String, dynamic>> syncBorrowerReturnReminders({
    int borrowerId = 1,
  }) {
    ensureSeeded();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final existingRemindersByKey = <String, Map<String, dynamic>>{};
    for (final note in notifications.value) {
      final key = note['reminder_key']?.toString();
      if (key != null && key.isNotEmpty) {
        existingRemindersByKey[key] = note;
      }
    }

    final generatedKeys = <String>{};
    final newlyAdded = <Map<String, dynamic>>[];
    final refreshedList = <Map<String, dynamic>>[...notifications.value];
    var nextId = _nextNotificationId();

    for (final order in orders.value) {
      final orderBorrowerId = order['borrower_id'] is int
          ? order['borrower_id'] as int
          : int.tryParse('${order['borrower_id']}') ?? 0;
      if (orderBorrowerId != borrowerId) continue;

      final status = order['status']?.toString() ?? 'preparing';
      if (status == 'received') continue;

      final orderId = order['id'] is int
          ? order['id'] as int
          : int.tryParse('${order['id']}') ?? 0;
      final orderNumber = order['order_number']?.toString() ?? 'KTB-$orderId';
      final rawItems = order['items'];
      if (rawItems is! List) continue;

      for (final rawItem in rawItems) {
        if (rawItem is! Map) continue;
        final bookId = rawItem['book_id'] is int
            ? rawItem['book_id'] as int
            : int.tryParse('${rawItem['book_id']}') ?? 0;
        final bookTitle = rawItem['book_title']?.toString() ?? '';
        final parsedDue = DateTime.tryParse(
          rawItem['return_date']?.toString() ?? '',
        );
        if (parsedDue == null) continue;

        final dueDay = DateTime(parsedDue.year, parsedDue.month, parsedDue.day);
        final remainingDays = dueDay.difference(today).inDays;

        // Track reminders for upcoming returns within 14 days (or overdue).
        if (remainingDays > 14) continue;

        final reminderKey = 'rem_${orderId}_$bookId';
        generatedKeys.add(reminderKey);

        final (String titleAr, String titleEn, String bodyAr, String bodyEn) =
            _buildReturnReminderCopy(
              bookTitle: bookTitle,
              orderNumber: orderNumber,
              remainingDays: remainingDays,
            );

        final previous = existingRemindersByKey[reminderKey];
        if (previous != null) {
          final idx = refreshedList.indexWhere(
            (item) => item['id'] == previous['id'],
          );
          if (idx >= 0) {
            refreshedList[idx] = <String, dynamic>{
              ...previous,
              'title_ar': titleAr,
              'title_en': titleEn,
              'body_ar': bodyAr,
              'body_en': bodyEn,
              'remaining_days': remainingDays,
            };
          }
        } else {
          final created = <String, dynamic>{
            'id': nextId++,
            'reminder_key': reminderKey,
            'target_role': 'borrower',
            'type': 'return_reminder',
            'title_ar': titleAr,
            'title_en': titleEn,
            'body_ar': bodyAr,
            'body_en': bodyEn,
            'related_order_id': orderId,
            'remaining_days': remainingDays,
            'is_read': false,
            'created_at': now.toIso8601String(),
          };
          newlyAdded.add(created);
          refreshedList.insert(0, created);
        }
      }
    }

    // Drop stale reminders whose orders moved to `received` / archived.
    refreshedList.removeWhere((item) {
      final key = item['reminder_key']?.toString();
      return key != null && key.isNotEmpty && !generatedKeys.contains(key);
    });

    notifications.value = refreshedList;
    return newlyAdded;
  }

  int _nextNotificationId() {
    var maxId = 0;
    for (final item in notifications.value) {
      final raw = item['id'];
      final parsed = raw is int ? raw : int.tryParse('$raw') ?? 0;
      if (parsed > maxId) maxId = parsed;
    }
    return maxId + 1;
  }

  (String, String, String, String) _buildReturnReminderCopy({
    required String bookTitle,
    required String orderNumber,
    required int remainingDays,
  }) {
    if (remainingDays < 0) {
      final overdue = -remainingDays;
      return (
        'تنبيه تأخير الإرجاع • $orderNumber',
        'Overdue Return Alert • $orderNumber',
        'تجاوزت موعد إرجاع «$bookTitle» بـ $overdue يوم.',
        'Overdue by $overdue days to return "$bookTitle".',
      );
    }
    if (remainingDays == 0) {
      return (
        'موعد الإرجاع اليوم • $orderNumber',
        'Due Today • $orderNumber',
        'يرجى إرجاع كتاب «$bookTitle» اليوم.',
        'Today is the return deadline for "$bookTitle".',
      );
    }
    if (remainingDays == 1) {
      return (
        'تذكير: الإرجاع غدًا • $orderNumber',
        'Due Tomorrow! • $orderNumber',
        'يتبقى يوم واحد فقط لإرجاع كتاب «$bookTitle».',
        'Due tomorrow! 1 day left to return "$bookTitle".',
      );
    }
    return (
      'تذكير بموعد الإرجاع • $orderNumber',
      'Return Reminder • $orderNumber',
      'متبقي $remainingDays أيام لإرجاع كتاب «$bookTitle».',
      '$remainingDays days left to return "$bookTitle".',
    );
  }

  /// Recalculates live `books_count` across [categories] from current [books].
  void recalculateCategoryCounts() {
    final countsByCategoryId = <int, int>{};
    for (final book in books.value) {
      final rawCatId = book['category_id'];
      final categoryId = rawCatId is int
          ? rawCatId
          : int.tryParse(rawCatId?.toString() ?? '') ?? 0;
      if (categoryId > 0) {
        countsByCategoryId[categoryId] =
            (countsByCategoryId[categoryId] ?? 0) + 1;
      }
    }

    categories.value = categories.value
        .map(
          (category) => <String, dynamic>{
            ...category,
            'books_count': countsByCategoryId[category['id']] ?? 0,
          },
        )
        .toList();
  }

  /// Centralized atomic stock validation and single deduction shared by
  /// Borrower and Owner status transitions into `sent`.
  ///
  /// Throws [insufficientStockExceptionBuilder] if any requested item lacks
  /// available stock before mutating [books].
  void deductStockForOrderItems(
    List<({int bookId, String bookTitle, int quantity})> items, {
    required Exception Function(String bookTitle)
    insufficientStockExceptionBuilder,
  }) {
    final booksSnapshot = books.value
        .map((book) => Map<String, dynamic>.from(book))
        .toList();
    final bookById = <int, Map<String, dynamic>>{};
    for (final book in booksSnapshot) {
      final rawId = book['id'];
      final id = rawId is int ? rawId : int.tryParse('$rawId') ?? 0;
      bookById[id] = book;
    }

    // Atomic validation pass before mutating any quantity.
    for (final item in items) {
      final bookMap = bookById[item.bookId];
      final rawQty = bookMap?['available_quantity'];
      final available = rawQty is int ? rawQty : int.tryParse('$rawQty') ?? 0;
      if (bookMap == null || available < item.quantity) {
        throw insufficientStockExceptionBuilder(item.bookTitle);
      }
    }

    // Deduct requested quantities and clamp safely at >= 0.
    for (final item in items) {
      final bookMap = bookById[item.bookId]!;
      final rawQty = bookMap['available_quantity'];
      final currentQty = rawQty is int ? rawQty : int.tryParse('$rawQty') ?? 0;
      bookMap['available_quantity'] = (currentQty - item.quantity).clamp(
        0,
        999999,
      );
    }

    books.value = booksSnapshot;
  }

  /// Clears all in-memory stores back to an unseeded state (useful for tests).
  void reset() {
    _seeded = false;
    users.value = [];
    currentUser.value = null;
    books.value = [];
    categories.value = [];
    orders.value = [];
    favoriteBookIds.value = {};
    notifications.value = [];
    reportSummary.value = {};
  }
}
