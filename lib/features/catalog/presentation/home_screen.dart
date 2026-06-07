import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/product_model.dart';
import '../data/catalog_repository.dart';
import '../../cart_checkout/presentation/providers/cart_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedCategory = 'BURGERS';
  final List<String> _categories = ['BURGERS', 'SANDWICH', 'FRIES', 'DRINKS'];
  bool _promoShown = false;
  late PageController _pageController;
  Timer? _carouselTimer;
  int _currentPage = 0;
  int _tapCount = 0;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.9);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_promoShown) {
        _showPromoPopup();
        _promoShown = true;
      }
      _startCarouselTimer();
    });
  }

  void _startCarouselTimer() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_pageController.hasClients) {
        final productsState = ref.read(productsProvider);
        if (productsState.value != null && productsState.value!.isNotEmpty) {
          final maxItems = productsState.value!.take(5).length;
          _currentPage++;
          if (_currentPage >= maxItems) {
            _currentPage = 0;
            _pageController.animateToPage(
              0,
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOutQuad,
            );
          } else {
            _pageController.animateToPage(
              _currentPage,
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOutQuad,
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _carouselTimer?.cancel();
    super.dispose();
  }

  void _showPromoPopup() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/discount_promo.png',
                fit: BoxFit.contain,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarousel(List<ProductModel> products) {
    // Show top 5 products as highlights
    final highlights = products.take(5).toList();
    if (highlights.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'TODAY\'S HIGHLIGHTS',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2),
          ),
        ),
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => _currentPage = index,
            itemCount: highlights.length,
            itemBuilder: (context, index) {
              final product = highlights[index];
              return GestureDetector(
                onTap: () => _showProductDetail(product),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    image: DecorationImage(
                      image: product.imageUrl.startsWith('assets/')
                          ? AssetImage(product.imageUrl) as ImageProvider
                          : NetworkImage(product.imageUrl),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                      ),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        Text('৳${product.price}', style: const TextStyle(color: Colors.orangeAccent, fontSize: 16, fontWeight: FontWeight.w600)),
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

  Widget _buildCategoryTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: SizedBox(
        height: 45,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final cat = _categories[index];
            final isSelected = _selectedCategory == cat;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.deepOrange : Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [if (isSelected) BoxShadow(color: Colors.deepOrange.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
                    border: Border.all(color: isSelected ? Colors.deepOrange : Colors.grey[300]!),
                  ),
                  child: Center(
                    child: Text(
                      cat,
                      style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProductList(List<ProductModel> products) {
    final filtered = products.where((p) => p.category.toUpperCase() == _selectedCategory).toList();

    if (filtered.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(child: Padding(padding: EdgeInsets.all(40), child: Text('No items in this category.'))),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = filtered[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey[200]!)),
              child: InkWell(
                onTap: () => _showProductDetail(product),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: product.imageUrl.startsWith('assets/')
                            ? Image.asset(product.imageUrl, width: 90, height: 90, fit: BoxFit.cover)
                            : Image.network(product.imageUrl, width: 90, height: 90, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(product.description, style: TextStyle(fontSize: 13, color: Colors.grey[600]), maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 8),
                            Text('৳${product.price}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                          ],
                        ),
                      ),
                      const Icon(Icons.add_circle, color: Colors.deepOrange, size: 28),
                    ],
                  ),
                ),
              ),
            );
          },
          childCount: filtered.length,
        ),
      ),
    );
  }

  Widget _buildReviews() {
    final reviews = [
      {'name': 'Ariful Islam', 'comment': 'The best burgers in town! The Beef Grilled Classic is a must-try.', 'rating': 5},
      {'name': 'Sarah Ahmed', 'comment': 'Fast delivery and the fries were super crispy. Love it!', 'rating': 5},
      {'name': 'Tanvir Rahman', 'comment': 'Classic Chicken Cheese Burger was juicy and delicious. Best value!', 'rating': 4},
      {'name': 'Nabila Hossain', 'comment': 'Great atmosphere and polite staff. The sandwiches are top-notch.', 'rating': 5},
      {'name': 'Karim Ullah', 'comment': 'The double beef burger is a monster! Finished it in one go.', 'rating': 5},
      {'name': 'Sumaiya Khatun', 'comment': 'Love the new app UI! Ordering is so much easier now.', 'rating': 5},
      {'name': 'Rakib Hasan', 'comment': 'Coke was chilled perfectly. Fries were seasoned well.', 'rating': 4},
      {'name': 'Zayan Ahmed', 'comment': 'Chicken Sandwich is my daily pick. Fresh and healthy.', 'rating': 5},
      {'name': 'Mitu Perveen', 'comment': 'Excellent service. Highly recommend the club sandwich.', 'rating': 5},
      {'name': 'Asif Mahmud', 'comment': 'Consistent taste every time. American Burger never disappoints!', 'rating': 5},
      {'name': 'Sajid Khan', 'comment': 'The drinks are always cold and the burgers are always hot. Perfect!', 'rating': 5},
      {'name': 'Lamia Islam', 'comment': 'Best French Fries in Dhaka! Perfectly salted and crispy.', 'rating': 5},
      {'name': 'Fahim Ahmed', 'comment': 'The app is so smooth. Got my food in 20 minutes!', 'rating': 5},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Text('AWESOME REVIEWS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange, letterSpacing: 1.1)),
        ),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final r = reviews[index];
              return Container(
                width: 260,
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: List.generate(5, (i) => Icon(Icons.star, size: 12, color: i < (r['rating'] as int) ? Colors.amber : Colors.grey[300]))),
                    const SizedBox(height: 8),
                    Expanded(child: Text(r['comment'] as String, style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic), maxLines: 2, overflow: TextOverflow.ellipsis)),
                    Text('- ${r['name']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGallery() {
    final List<String> galleryImages = [
      'assets/images/gallery/Beef Burger.jpeg',
      'assets/images/gallery/Beef Grilled Cheese Sandwich.jpeg',
      'assets/images/gallery/Beef Grilled Classic Cheese Sandwich.jpeg',
      'assets/images/gallery/Beef Grilled Sandwich.jpeg',
      'assets/images/gallery/Chicken Cheese Burger.jpeg',
      'assets/images/gallery/Chicken Classic Burger 2.jpeg',
      'assets/images/gallery/Chicken Classic Burger.jpeg',
      'assets/images/gallery/Chicken Classic Sandwich.jpeg',
      'assets/images/gallery/Chicken Grilled Classic Cheese Sandwich.jpeg',
      'assets/images/gallery/Club Cheese Sandwich.jpeg',
      'assets/images/gallery/Club Sandwich Combo.jpeg',
      'assets/images/gallery/Club Sandwich.jpeg',
      'assets/images/gallery/cover.jpeg',
      'assets/images/gallery/Double Chicken Cheese Burger.jpeg',
      'assets/images/gallery/Dubble Beef Classic Cheese Burger.jpeg',
      'assets/images/gallery/review phooto.jpeg',
      'assets/images/gallery/review photo.jpeg',
      'assets/images/gallery/Toasted Sandwich.jpeg',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Text('CUSTOMER MOMENTS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange, letterSpacing: 1.1)),
        ),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: galleryImages.length,
            itemBuilder: (context, index) => Container(
              width: 260,
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))]),
              child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.asset(galleryImages[index], fit: BoxFit.cover)),
            ),
          ),
        ),
      ],
    );
  }

  void _showProductDetail(ProductModel product) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    child: product.imageUrl.startsWith('assets/')
                        ? Image.asset(product.imageUrl, width: double.infinity, height: 260, fit: BoxFit.cover)
                        : Image.network(product.imageUrl, width: double.infinity, height: 260, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, shadows: [Shadow(blurRadius: 10, color: Colors.black)]),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
                        Text('৳${product.price}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(product.description, style: TextStyle(fontSize: 15, color: Colors.grey[600], height: 1.5)),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        onPressed: () {
                          ref.read(cartProvider.notifier).addProduct(product);
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to basket!'), behavior: SnackBarBehavior.floating));
                        },
                        child: const Text('Add to Basket', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final cartState = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 80,
            floating: true,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.white,
            title: GestureDetector(
              onTapDown: (_) {
                // Tracking taps for hidden admin portal
                _tapCount++;
                if (_tapTimer?.isActive ?? false) _tapTimer!.cancel();
                _tapTimer = Timer(const Duration(milliseconds: 500), () => _tapCount = 0);
                if (_tapCount >= 3) {
                  _tapCount = 0;
                  context.push('/admin');
                }
              },
              child: const Text('American Burger', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 22))
            ),
            actions: [
              IconButton(icon: const Icon(Icons.person_outline, color: Colors.black), onPressed: () => context.push('/profile')),
              const SizedBox(width: 8),
            ],
          ),
          productsAsync.when(
            data: (products) => SliverToBoxAdapter(
              child: Column(
                children: [
                  _buildCarousel(products),
                  _buildCategoryTabs(),
                ],
              ),
            ),
            loading: () => const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
            error: (e, _) => SliverToBoxAdapter(child: Center(child: Text('Error: $e'))),
          ),
          productsAsync.when(
            data: (products) => _buildProductList(products),
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (e, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildReviews(),
                _buildGallery(),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/cart'),
        backgroundColor: Colors.deepOrange,
        icon: Badge(
          label: Text('${cartState.items.length}'),
          isLabelVisible: cartState.items.isNotEmpty,
          child: const Icon(Icons.shopping_basket, color: Colors.white),
        ),
        label: const Text('View Basket', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
