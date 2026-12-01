/// Static string and asset path constants used throughout CampusKart.
abstract final class AppStrings {
  // ── Asset Paths ─────────────────────────────────────────────────────────
  static const String logoMarkAsset = 'assets/images/campuskart_logo_mark.png';
  static const String logoLightAsset =
      'assets/images/campuskart_logo_light.png';
  static const String wordmarkAsset = 'assets/images/campuskart_wordmark.png';
  static const String heroEmblemAsset =
      'assets/images/campuskart_hero_emblem.png';

  // ── App Identity ────────────────────────────────────────────────────────
  static const String appName = 'CampusKart';
  static const String appTagline = 'BUEST Campus Marketplace';
  static const String appSubTagline =
      'Buy and sell verified student gear on campus. Trade safely without sharing personal numbers.';
  static const String universityName = 'BUEST';
  static const String universityFullName =
      'Baddi University of Emerging Sciences and Technology';
  static const String campusBadge = 'BUEST Verified';
  static const String adminConsoleTitle = 'CampusKart Admin';

  // ── Auth ────────────────────────────────────────────────────────────────
  static const String login = 'Sign in';
  static const String register = 'Create account';
  static const String email = 'Campus email';
  static const String password = 'Password';
  static const String confirmPassword = 'Confirm password';
  static const String displayName = 'Full name';
  static const String forgotPassword = 'Forgot password?';
  static const String noAccount = 'New to CampusKart?';
  static const String alreadyHaveAccount = 'Already have an account?';
  static const String signOut = 'Sign out';
  static const String campusEmailHint = 'e.g. aarav.23ucs102@baddiuniv.ac.in';
  static const String quickDemoLogin = 'Continue with Demo Student';

  // ── Listings ────────────────────────────────────────────────────────────
  static const String listings = 'Listings';
  static const String createListing = 'Create listing';
  static const String sellAnItem = 'Sell an item';
  static const String listSomethingUseful = 'List an item for campus pickup';
  static const String itemTitle = 'Item title';
  static const String priceInr = 'Price (INR)';
  static const String description = 'Description';
  static const String condition = 'Condition';
  static const String category = 'Category';
  static const String photos = 'Photos';
  static const String publishListing = 'Publish listing';
  static const String enhanceWithAi = 'AI Assist';
  static const String markAsSold = 'Mark as sold';
  static const String markAsReserved = 'Mark as reserved';
  static const String markAsActive = 'Relist as active';
  static const String deleteListing = 'Delete listing';
  static const String searchHint = 'Search textbooks, calculators, cycles...';
  static const String comingSoon = 'Coming Soon';
  static const String addToWatchlist = 'Save to watchlist';
  static const String savedToWatchlist = 'Saved';
  static const String safeMeetupSpot = 'Campus meetup spot';
  static const String privacyNotice =
      'Keep chats on CampusKart. Phone numbers and external handles are filtered automatically.';

  // ── Categories ──────────────────────────────────────────────────────────
  static const String categoryAll = 'All';
  static const String categoryBooks = 'Books';
  static const String categoryElectronics = 'Electronics';
  static const String categoryLabGear = 'Lab Gear';
  static const String categoryCycles = 'Cycles';
  static const String categoryFurniture = 'Furniture';
  static const String categoryHostel = 'Hostel';
  static const String categoryClothing = 'Clothing';
  static const String categoryOther = 'Other';

  static const List<String> categories = [
    categoryAll,
    categoryBooks,
    categoryElectronics,
    categoryLabGear,
    categoryCycles,
    categoryHostel,
    categoryFurniture,
    categoryClothing,
    categoryOther,
  ];

  // ── Condition & Status Labels ───────────────────────────────────────────
  static const String conditionNew = 'New';
  static const String conditionLikeNew = 'Like New';
  static const String conditionGood = 'Good';
  static const String conditionFair = 'Fair';

  static const String statusActive = 'Active';
  static const String statusReserved = 'Reserved';
  static const String statusSold = 'Sold';

  // ── Verified BUEST Meetup Spots ─────────────────────────────────────────
  static const List<String> campusMeetupSpots = [
    'Central Library',
    'Cafeteria Block',
    'Block A Hostel Gate',
    'Block B Hostel Gate',
    'Admin Block Courtyard',
    'CSE Block Atrium',
  ];

  // ── Chat ────────────────────────────────────────────────────────────────
  static const String messages = 'Messages';
  static const String inbox = 'Inbox';
  static const String messageSeller = 'Message seller';
  static const String typeAMessage = 'Write a message...';
  static const String smartReplies = 'Smart replies';
  static const String noMessages = 'No messages yet.';
  static const String noChats = 'No conversations yet.';

  // ── Profile ─────────────────────────────────────────────────────────────
  static const String profile = 'Profile';
  static const String myListings = 'My listings';
  static const String watchlist = 'Watchlist';
  static const String campusLocation = 'Hostel / Department';
  static const String joined = 'Joined';
  static const String editProfile = 'Edit profile';

  // ── Generic ─────────────────────────────────────────────────────────────
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';
  static const String delete = 'Delete';
  static const String loading = 'Loading...';
  static const String retry = 'Retry';
  static const String somethingWentWrong =
      'Something went wrong. Please try again.';
  static const String noResultsFound = 'No matching listings found.';
}
