import 'models.dart';

/// First-run data: a small restaurant menu, three delivery zones and two promo
/// codes. Nothing here is personal; it is a starting point the manager edits.
class Seed {
  const Seed._();

  static const List<MenuCategory> categories = [
    MenuCategory(id: 'cat-grill', name: 'مشويات', sortOrder: 0),
    MenuCategory(id: 'cat-sandwich', name: 'ساندوتشات', sortOrder: 1),
    MenuCategory(id: 'cat-side', name: 'مقبلات', sortOrder: 2),
    MenuCategory(id: 'cat-drink', name: 'مشروبات', sortOrder: 3),
    MenuCategory(id: 'cat-dessert', name: 'حلويات', sortOrder: 4),
  ];

  static const List<MenuItem> items = [
    MenuItem(id: 'it-kebab', categoryId: 'cat-grill', name: 'كباب مشوي', price: 18000, description: 'ربع كيلو مع أرز وسلطة'),
    MenuItem(id: 'it-kofta', categoryId: 'cat-grill', name: 'كفتة مشوية', price: 15500, description: 'ربع كيلو كفتة بلدي'),
    MenuItem(id: 'it-shish', categoryId: 'cat-grill', name: 'شيش طاووق', price: 16500, description: 'سيخ شيش مع صوص ثوم'),
    MenuItem(id: 'it-mixed', categoryId: 'cat-grill', name: 'مشكل مشاوي', price: 29000, description: 'كباب وكفتة وشيش'),
    MenuItem(id: 'it-chicken', categoryId: 'cat-grill', name: 'فرخة مشوية', price: 24000, description: 'نص فرخة مع توابعها'),
    MenuItem(id: 'it-fahita', categoryId: 'cat-sandwich', name: 'ساندوتش فاهيتا', price: 7500, description: 'فراخ فاهيتا مع جبنة'),
    MenuItem(id: 'it-hawawshi', categoryId: 'cat-sandwich', name: 'حواوشي بلدي', price: 6500, description: 'لحم مفروم في عيش بلدي'),
    MenuItem(id: 'it-falafel', categoryId: 'cat-sandwich', name: 'ساندوتش طعمية', price: 2500, description: 'طعمية وسلطة طحينة'),
    MenuItem(id: 'it-rice', categoryId: 'cat-side', name: 'أرز بالشعرية', price: 3500),
    MenuItem(id: 'it-salad', categoryId: 'cat-side', name: 'سلطة خضراء', price: 2000),
    MenuItem(id: 'it-tahina', categoryId: 'cat-side', name: 'طحينة', price: 1500),
    MenuItem(id: 'it-soup', categoryId: 'cat-side', name: 'شوربة عدس', price: 3000),
    MenuItem(id: 'it-cola', categoryId: 'cat-drink', name: 'كولا ٣٣٠', price: 2000),
    MenuItem(id: 'it-juice', categoryId: 'cat-drink', name: 'عصير مانجو', price: 4500, description: 'طازج'),
    MenuItem(id: 'it-tea', categoryId: 'cat-drink', name: 'شاي', price: 1000),
    MenuItem(id: 'it-water', categoryId: 'cat-drink', name: 'مياه معدنية', price: 1000),
    MenuItem(id: 'it-basbousa', categoryId: 'cat-dessert', name: 'بسبوسة', price: 4000),
    MenuItem(id: 'it-ricepudding', categoryId: 'cat-dessert', name: 'رز بلبن', price: 3500),
    MenuItem(id: 'it-omali', categoryId: 'cat-dessert', name: 'أم علي', price: 5500),
  ];

  static const List<DeliveryZone> zones = [
    DeliveryZone(id: 'zone-downtown', name: 'وسط البلد', fee: 1000, etaMinutes: 20),
    DeliveryZone(id: 'zone-bandar', name: 'بندر سوهاج', fee: 1500, etaMinutes: 30),
    DeliveryZone(id: 'zone-thani', name: 'الحي الثاني', fee: 2000, etaMinutes: 40),
  ];

  static const List<PromoCode> promos = [
    PromoCode(code: 'ZUR10', kind: DiscountKind.percent, value: 10),
    PromoCode(code: 'WELCOME15', kind: DiscountKind.fixed, value: 1500),
  ];

  static const String restaurantName = 'مطعم زُر';
  static const String managerPin = '2468';
}
