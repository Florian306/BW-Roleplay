# Changelog

## [1.1.1] - 2026-01-12
### Security & Stability
- **Resource Name Enforcement:** Added strict startup check in `server/main.lua` to enforce folder name `unicore_banking`.
  - Prevents breaking changes due to renaming.
  - Ensures event listeners and NUI callbacks function correctly.
- **Fixed SQL Error:** Resolved `near ''38''` syntax error during card creation by enforcing numeric types for `LIMIT` in transaction history queries.
- **Fixed NUI Error:** Resolved `transactions.map is not a function` by ensuring robust array conversion for transaction data in `nui/js/transactions.js`.

## [1.1.0] - 2026-01-08
### Added - Physical Card System
- **Physical Card Authentication:** Players can now use physical bank cards from their inventory to access accounts
- **Card Owner Access:** Physical cards grant access to the card owner's account, not the current player's account
- **ATM Integration:** Physical cards can be used at ATMs with PIN authentication
- **Security System:** PIN verification required for physical card usage
- **Inventory Detection:** Automatic detection of physical cards in player inventory (ox_inventory)
- **Session Management:** Secure session handling for physical card authentication
- **Withdraw/Deposit:** Full banking operations available through physical cards
- **Card Metadata:** Physical cards store owner identifier and card number

### Added - Locker System Enhancements
- **Locker Cancellation:** Players can now cancel their locker rental and receive a prorated refund based on remaining days
- **Transaction Logging:** Locker rental and cancellation now appear in transaction history
- **Empty Locker Check:** System verifies locker is empty before allowing cancellation (ox_inventory integration)
- **Refund Calculation:** Automatic calculation of refund amount: `(Remaining Days / Total Days) * Rental Price`
- **Confirmation Modal:** Enhanced modal showing estimated refund and remaining days before cancellation
- **Locale Support:** Full German and English translations for all locker cancellation features

### Added - Card Unblock System
- **Bank Proximity Check:** Card unblocking now requires player to be at a bank (20m radius)
- **Client-Side Validation:** `checkAtBank` callback verifies location before allowing unblock
- **Improved Security:** Prevents remote card unblocking exploits

### Fixed
- **Card Unblock Bug:** Fixed issue where players couldn't unblock cards at Pacific Standard Bank
- **Bank Radius:** Increased proximity detection from 5m to 20m for larger bank buildings
- **NUI Callbacks:** Registered missing `checkAtBank` and `cancelLocker` callbacks
- **Locale Display:** Fixed locale keys showing instead of translated text in modals

### Improved
- **Debug Logging:** Removed excessive debug logs from production code:
  - Removed fetchNUI debug logs
  - Removed physical card session logs
  - Removed ATM authentication debug logs
  - Removed card status polling logs
  - Removed unblock card debug prints
- **UI Polish:** Enhanced cancellation modal with styled info boxes and color-coded warnings
- **Code Quality:** Cleaned up commented debug code and improved readability

### Technical Details
- **Transaction Types Added:**
  - `locker_rental` - Records locker rental payments
  - `locker_cancellation` - Records refunds from locker cancellation
- **Metadata Tracking:** Transaction metadata includes locker number, remaining days, and refund amounts
- **Database Operations:** Proper cleanup of locker records on cancellation

## [1.0.1] - 2026-01-07
### Added
- **Investment UI:** New, refined design for investment cards with subtle glassmorphism and reduced motion.
- **Availability Bar:** Repositioned to the bottom of cards with a cleaner, slimmer look.

### Fixed
- **Card Printing:** Fixed `GetCards` error and ensured physical card printing works correctly.
- **Investment Prices:** Balanced starting market logic (reduced penalty for low demand assets).
- **UI Layout:** Fixed "VERKAUFEN" button text being cut off by adjusting font size and padding.
- **Dependencies:** Made `ox_inventory` optional in `fxmanifest.lua` (prevents auto-start).

## [1.0.0] - Prior Release
- Initial release of UniCore Banking Refactor.
