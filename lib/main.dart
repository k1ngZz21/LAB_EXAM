import 'package:flutter/material.dart';

void main() {
  runApp(const BookhavenApp());
}

class BookhavenApp extends StatelessWidget {
  const BookhavenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bookhaven',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFCFAF7),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8C4A35),
          surface: const Color(0xFFFCFAF7),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 56,
            height: 1.05,
            fontWeight: FontWeight.w700,
            color: Color(0xFF211A17),
          ),
          headlineMedium: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF211A17),
          ),
        ),
      ),
      home: const BookhavenHome(),
    );
  }
}

class Book {
  final String title;
  final String author;
  final String price;
  final String image;
  final String category;
  final double rating;

  const Book({
    required this.title,
    required this.author,
    required this.price,
    required this.image,
    required this.category,
    required this.rating,
  });
}

const books = [
  Book(
    title: 'The Midnight Library',
    author: 'Matt Haig',
    price: '\$18.99',
    category: 'Fiction',
    rating: 4.8,
    image: 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&w=700&q=85',
  ),
  Book(
    title: 'Atomic Habits',
    author: 'James Clear',
    price: '\$21.50',
    category: 'Self-growth',
    rating: 4.9,
    image: 'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?auto=format&fit=crop&w=700&q=85',
  ),
  Book(
    title: 'The Secret History',
    author: 'Donna Tartt',
    price: '\$16.75',
    category: 'Mystery',
    rating: 4.7,
    image: 'https://images.unsplash.com/photo-1516979187457-637abb4f9353?auto=format&fit=crop&w=700&q=85',
  ),
  Book(
    title: 'Where the Crawdads Sing',
    author: 'Delia Owens',
    price: '\$14.99',
    category: 'Romance',
    rating: 4.6,
    image: 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?auto=format&fit=crop&w=700&q=85',
  ),
];

class BookhavenHome extends StatefulWidget {
  const BookhavenHome({super.key});

  @override
  State<BookhavenHome> createState() => _BookhavenHomeState();
}

class _BookhavenHomeState extends State<BookhavenHome> {
  int cartCount = 0;
  final Set<String> favorites = {};
  String selectedCategory = 'All';
  final TextEditingController searchController = TextEditingController();

  void addToCart() {
    setState(() => cartCount++);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 720;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Header(isMobile: isMobile, cartCount: cartCount)),
          SliverToBoxAdapter(child: _Hero(isMobile: isMobile)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 64, vertical: 54),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Popular this week',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      if (!isMobile)
                        TextButton(
                          onPressed: () {},
                          child: const Text(
                            'View all',
                            style: TextStyle(
                              color: Color(0xFF8C4A35),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (isMobile)
                    Column(
                      children: books
                          .map((book) => Padding(
                                padding: const EdgeInsets.only(bottom: 26),
                                child: _BookCard(
                                  book: book,
                                  favorite: favorites.contains(book.title),
                                  onFavorite: () => setState(() {
                                    favorites.contains(book.title)
                                        ? favorites.remove(book.title)
                                        : favorites.add(book.title);
                                  }),
                                  onAdd: addToCart,
                                ),
                              ))
                          .toList(),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = width < 1050 ? 3 : 4;
                        final gap = 22.0;
                        final cardWidth =
                            (constraints.maxWidth - (gap * (columns - 1))) / columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: 28,
                          children: books
                              .take(columns)
                              .map((book) => SizedBox(
                                    width: cardWidth,
                                    child: _BookCard(
                                      book: book,
                                      favorite: favorites.contains(book.title),
                                      onFavorite: () => setState(() {
                                        favorites.contains(book.title)
                                            ? favorites.remove(book.title)
                                            : favorites.add(book.title);
                                      }),
                                      onAdd: addToCart,
                                    ),
                                  ))
                              .toList(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: _Categories(isMobile: isMobile)),
          const SliverToBoxAdapter(child: _Newsletter()),
          const SliverToBoxAdapter(child: _Footer()),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isMobile, required this.cartCount});

  final bool isMobile;
  final int cartCount;

  @override
  Widget build(BuildContext context) {
    final useCompactNavigation = MediaQuery.sizeOf(context).width < 1080;

    return Container(
      height: isMobile ? 70 : 82,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 64),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFECE7E1))),
      ),
      child: Row(
        children: [
          if (!isMobile) const Icon(Icons.menu_book_rounded, color: Color(0xFF8C4A35), size: 27),
          if (!isMobile) const SizedBox(width: 10),
          const Text(
            'Bookhaven',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: Color(0xFF30231E),
            ),
          ),
          if (!useCompactNavigation) ...[
            const Spacer(),
            const _NavLink('Sales & Orders'),
            const SizedBox(width: 16),
            const _NavLink('Book Inventory'),
            const SizedBox(width: 16),
            const _NavLink('Customers'),
            const SizedBox(width: 16),
            const _NavLink('Reports'),
            const SizedBox(width: 16),
          ] else
            ...[
              const Spacer(),
              PopupMenuButton<String>(
                tooltip: 'Open navigation menu',
                icon: const Icon(Icons.menu, color: Color(0xFF30231E)),
                onSelected: (_) {},
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'sales', child: Text('Sales & Orders')),
                  PopupMenuItem(value: 'inventory', child: Text('Book Inventory')),
                  PopupMenuItem(value: 'customers', child: Text('Customers')),
                  PopupMenuItem(value: 'reports', child: Text('Reports')),
                ],
              ),
            ],
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search_rounded, color: Color(0xFF30231E)),
          ),
          const SizedBox(width: 3),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF30231E)),
              ),
              if (cartCount > 0)
                Positioned(
                  right: 0,
                  top: 2,
                  child: Container(
                    width: 17,
                    height: 17,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFF8C4A35),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$cartCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
          if (!isMobile) ...[
            const SizedBox(width: 10),
            const CircleAvatar(
              radius: 18,
              backgroundColor: Color(0xFFE7D8CB),
              child: Icon(Icons.person_outline, size: 19, color: Color(0xFF6D5B51)),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF514740),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.isMobile});
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: isMobile ? 520 : 460),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF3EAE2), Color(0xFFE8D7C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: EdgeInsets.fromLTRB(isMobile ? 20 : 64, 42, isMobile ? 20 : 64, 42),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _HeroCopy(isMobile: true),
                const SizedBox(height: 30),
                const _HeroBooks(),
              ],
            )
          : Row(
              children: [
                const Expanded(child: _HeroCopy()),
                const SizedBox(width: 50),
                SizedBox(width: 530, height: 376, child: const _HeroBooks()),
              ],
            ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({this.isMobile = false});
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Find your next great read',
          style: TextStyle(
            color: Color(0xFF8C4A35),
            fontSize: 13,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Stories that stay\nwith you.',
          style: isMobile
              ? const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 46,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF211A17),
                )
              : Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 20),
        const SizedBox(
          width: 440,
          child: Text(
            'Explore a thoughtful collection of books chosen to spark curiosity, comfort the heart, and open new worlds.',
            style: TextStyle(
              height: 1.6,
              fontSize: 16,
              color: Color(0xFF685A52),
            ),
          ),
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8C4A35),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          child: const Text(
            'Explore collection',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _HeroBooks extends StatelessWidget {
  const _HeroBooks();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final coverWidth = constraints.maxWidth < 430 ? 130.0 : 150.0;
        final coverHeight = constraints.maxWidth < 430 ? 220.0 : 250.0;
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              right: 0,
              top: 20,
              child: Container(
                width: constraints.maxWidth * 0.78,
                height: constraints.maxHeight * 0.78,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7C3AF),
                  borderRadius: BorderRadius.circular(180),
                ),
              ),
            ),
            Positioned(
              left: 20,
              bottom: 12,
              child: Transform.rotate(
                angle: -0.10,
                child: _Cover('https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&w=700&q=85', coverWidth, coverHeight),
              ),
            ),
            Positioned(
              right: 26,
              bottom: 0,
              child: Transform.rotate(
                angle: 0.10,
                child: _Cover('https://images.unsplash.com/photo-1543002588-bfa74002ed7e?auto=format&fit=crop&w=700&q=85', coverWidth, coverHeight),
              ),
            ),
            Positioned(
              top: 0,
              child: _Cover('https://images.unsplash.com/photo-1516979187457-637abb4f9353?auto=format&fit=crop&w=700&q=85', coverWidth, coverHeight),
            ),
          ],
        );
      },
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(this.url, this.width, this.height);
  final String url;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(color: Color(0x26000000), blurRadius: 18, offset: Offset(0, 10)),
        ],
        gradient: const LinearGradient(
          colors: [Color(0xFFB36D52), Color(0xFF56372F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(decoration: BoxDecoration(color: Color(0x19000000))),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'BOOKHAVEN',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontFamily: 'Georgia',
                    fontSize: width < 140 ? 13 : 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.favorite,
    required this.onFavorite,
    required this.onAdd,
  });

  final Book book;
  final bool favorite;
  final VoidCallback onFavorite;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 0.82,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    book.image,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFC69B7A), Color(0xFF704C40)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.menu_book_outlined,
                          size: 54,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: IconButton(
                    onPressed: onFavorite,
                    icon: Icon(
                      favorite ? Icons.favorite : Icons.favorite_border,
                      size: 20,
                      color: favorite ? const Color(0xFF8C4A35) : const Color(0xFF493B35),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          book.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF30231E),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          book.author,
          style: const TextStyle(fontSize: 13, color: Color(0xFF81766F)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              book.price,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF8C4A35),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: onAdd,
              tooltip: 'Add to cart',
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFF1E8DF),
                foregroundColor: const Color(0xFF8C4A35),
              ),
              icon: const Icon(Icons.add_shopping_cart_outlined, size: 19),
            ),
          ],
        ),
      ],
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.isMobile});
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final categories = [
      ('Fiction', Icons.menu_book_outlined),
      ('Mystery', Icons.search),
      ('Romance', Icons.favorite_border),
      ('Biography', Icons.person_outline),
      ('Science', Icons.science_outlined),
    ];

    return Container(
      width: double.infinity,
      color: const Color(0xFF2F2925),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 64, vertical: 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Browse by category',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: categories
                .map(
                  (category) => Container(
                    width: isMobile ? (MediaQuery.sizeOf(context).width - 54) / 2 : 205,
                    height: 92,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A3330),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF4C4440)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {},
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Icon(category.$2, color: const Color(0xFFD8A98A), size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                category.$1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _Newsletter extends StatelessWidget {
  const _Newsletter();

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 720;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 20 : 64,
        vertical: isMobile ? 42 : 58,
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 1180),
        padding: EdgeInsets.all(isMobile ? 24 : 36),
        decoration: BoxDecoration(
          color: const Color(0xFFF1E8DF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _NewsletterCopy(),
                  SizedBox(height: 20),
                  _NewsletterForm(),
                ],
              )
            : Row(
                children: const [
                  Expanded(child: _NewsletterCopy()),
                  SizedBox(width: 40),
                  SizedBox(width: 430, child: _NewsletterForm()),
                ],
              ),
      ),
    );
  }
}

class _NewsletterCopy extends StatelessWidget {
  const _NewsletterCopy();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A good read, delivered.',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 27,
            fontWeight: FontWeight.w700,
            color: Color(0xFF30231E),
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Fresh releases, staff picks, and reading lists every month.',
          style: TextStyle(fontSize: 14, color: Color(0xFF756960)),
        ),
      ],
    );
  }
}

class _NewsletterForm extends StatelessWidget {
  const _NewsletterForm();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Email address',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderSide: BorderSide.none,
                borderRadius: BorderRadius.horizontal(left: Radius.circular(6)),
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8C4A35),
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(116, 56),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(right: Radius.circular(6)),
            ),
          ),
          child: const Text('Subscribe'),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 720;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 20 : 64,
        vertical: 28,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFECE7E1))),
      ),
      child: Row(
        children: [
          const Icon(Icons.menu_book_rounded, color: Color(0xFF8C4A35), size: 20),
          const SizedBox(width: 8),
          const Text(
            'Bookhaven',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontWeight: FontWeight.w700,
              color: Color(0xFF30231E),
            ),
          ),
          const Spacer(),
          if (!isMobile)
            const Text(
              '© 2026 Bookhaven',
              style: TextStyle(fontSize: 12, color: Color(0xFF81766F)),
            ),
        ],
      ),
    );
  }
}
