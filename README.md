# Restaurant POS

**التجربة الحية:** https://jasser7.github.io/restaurant-pos/


An Arabic, right-to-left point of sale for a small restaurant. It covers the whole
counter shift: take the order, apply a discount, add a delivery zone, collect cash or
InstaPay, print the receipt, and close the shift with a report.

![The till](screenshots/02-till.png)

## What it does

**Roles.** The app opens on a role screen. A cashier walks straight in; a manager
unlocks the till with a PIN (default `2468`, changeable in settings). Only the manager
sees menu management, delivery zones, promo codes and the shift close button.

**The till.** Categories on the right, the menu grid in the middle, the cart on the
left. Tapping an item adds it, the cart shows quantities with plus/minus controls, and
the order can be dine-in, takeaway or delivery. On a narrow screen the cart collapses
into a bottom bar and opens as a sheet.

**Typed discounts.** A discount can be a percentage, a fixed amount, or a promo code
(`SAVE10` for 10%, `WELCOME15` for 15 EGP out of the box). Discounts apply to the items
only: a delivery fee is added after the discount and is never discounted, and no total
can go negative.

**Delivery zones.** Each zone carries its own fee and ETA. Choosing a zone switches the
order to delivery and adds the fee to the total.

**Payment.** Cash with quick-amount chips and change due, or InstaPay with a reminder to
confirm the transfer first. Every paid order gets a receipt dialog with the line items,
discount, delivery fee and change.

**Shift closing.** The shift screen totals orders, gross, discounts, delivery fees and
the net split by payment method (cash in the drawer versus InstaPay in the wallet).
Closing a shift stores an immutable record and starts a fresh one.

**Menu management.** Add, edit, delete and temporarily hide menu items, manage
categories (a category with items cannot be deleted), edit zones and promo codes, rename
the restaurant and change the manager PIN.

![Shift report](screenshots/04-shift.png)

## Money handling

Money is stored as integer piastres (1 EGP = 100 piastres), never as a double, so no
rounding error can reach a receipt or a shift report. Percentage discounts round half up
on whole piastres; fixed discounts are clamped to the subtotal. The single pricing
function in `lib/domain/pricing.dart` is used by the cart, the receipt and the shift
report, so the three can never disagree.

## Persistence

The whole document (menu, zones, promos, current orders, closed shifts, settings) is
serialised to JSON and stored through a small `StateStorage` interface, backed by
`shared_preferences` on device and in memory in tests. Every mutation is written
immediately, so closing the app never loses a paid order. Corrupt stored data falls back
to the seeded menu instead of crashing.

## Project layout

```
lib/
  core/        money formatting, theme
  data/        models, seed data, storage, AppStore (ChangeNotifier)
  domain/      pricing, cart and shift totals (pure Dart, no Flutter imports)
  ui/          screens and widgets, PosController for the till state
test/          unit tests for money, pricing, cart, shift and the store, plus widget tests
```

## Running it

```
flutter pub get
flutter run            # any device
flutter run -d chrome  # web
flutter test
flutter analyze
```

The web release build used for the screenshots:

```
flutter build web --release
```

## Fonts

The UI uses IBM Plex Sans Arabic (SIL Open Font License 1.1), bundled in
`assets/fonts/` so Arabic text renders identically on every platform.

## Licence

MIT. See [LICENSE](LICENSE).
