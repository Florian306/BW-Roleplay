-- ============================================================================
-- UniCore Banking - English Locale
-- ============================================================================

Locales = Locales or {}

Locales['en'] = {
    -- ============================================================================
    -- GENERAL
    -- ============================================================================
    ['banking'] = 'Banking',
    ['bank'] = 'Bank',
    ['atm'] = 'ATM',
    ['open_banking'] = 'Open Banking',
    ['close'] = 'Close',
    ['confirm'] = 'Confirm',
    ['cancel'] = 'Cancel',
    ['card_order_fee'] = 'Card Fee',
    ['back'] = 'Back',
    ['next'] = 'Next',
    ['loading'] = 'Loading...',
    ['success'] = 'Success',
    ['error'] = 'Error',
    ['warning'] = 'Warning',
    ['daily_limit'] = 'Daily Limit (Available)',
    ['withdraw_limit'] = 'Max Per Withdrawal',
    
    -- ============================================================================
    -- NAVIGATION
    -- ============================================================================
    ['nav_dashboard'] = 'Dashboard',
    ['nav_accounts'] = 'Accounts',
    ['nav_transfer'] = 'Transfer',
    ['nav_transactions'] = 'Transactions',
    ['nav_cards'] = 'Cards',
    ['nav_loans'] = 'Loans',
    ['nav_investments'] = 'Investments',
    ['nav_settings'] = 'Settings',
    
    -- ============================================================================
    -- DASHBOARD
    -- ============================================================================
    ['welcome'] = 'Welcome, %s',
    ['total_balance'] = 'Total Balance',
    ['cash_balance'] = 'Cash',
    ['bank_balance'] = 'Bank Account',
    ['crypto_balance'] = 'Cryptocurrency',
    ['quick_actions'] = 'Quick Actions',
    ['recent_transactions'] = 'Recent Transactions',
    ['no_transactions'] = 'No transactions available',
    
    -- ============================================================================
    -- ACCOUNTS
    -- ============================================================================
    ['my_accounts'] = 'My Accounts',
    ['account_type'] = 'Account Type',
    ['account_number'] = 'Account Number',
    ['account_balance'] = 'Balance',
    ['account_status'] = 'Status',
    ['create_account'] = 'Create Account',
    ['personal_account'] = 'Personal Account',
    ['business_account'] = 'Business Account',
    ['savings_account'] = 'Savings Account',
    ['account_active'] = 'Active',
    ['account_frozen'] = 'Frozen',
    ['account_closed'] = 'Closed',

    -- Account Badges
    ['badge_popular'] = 'Popular',
    ['badge_recommended'] = 'Recommended',
    
    -- Account Benefits
    ['benefit_free'] = 'Free',
    ['benefit_instant'] = 'Instant Availability',
    ['benefit_online'] = 'Online Banking',
    ['benefit_interest'] = '2% Interest p.a.',
    ['benefit_monthly'] = 'Monthly Payout',
    ['benefit_secure'] = 'Secure',
    ['benefit_business'] = 'Business Features',
    ['benefit_multiuser'] = 'Multi-User',
    ['benefit_accounting'] = 'Accounting',
    
    -- Account Limits
    ['limit_unlimited'] = 'Unlimited',
    ['limit_up_to'] = 'Up to %s',
    
    -- ============================================================================
    -- DEPOSIT / WITHDRAW
    -- ============================================================================
    ['deposit'] = 'Deposit',
    ['withdraw'] = 'Withdraw',
    ['amount'] = 'Amount',
    ['enter_amount'] = 'Enter Amount',
    ['deposit_cash'] = 'Deposit Cash',
    ['withdraw_cash'] = 'Withdraw Cash',
    ['available_cash'] = 'Available Cash',
    ['available_bank'] = 'Available Bank Balance',
    
    -- ============================================================================
    -- TRANSFER
    -- ============================================================================
    ['transfer'] = 'Transfer',
    ['transfer_money'] = 'Transfer Money',
    ['recipient'] = 'Recipient',
    ['recipient_id'] = 'Recipient ID',
    ['recipient_account'] = 'Recipient Account',
    ['description'] = 'Description',
    ['transfer_fee'] = 'Transfer Fee',
    ['total_amount'] = 'Total Amount',
    ['send_money'] = 'Send Money',
    
    -- ============================================================================
    -- TRANSACTIONS
    -- ============================================================================
    ['transaction_history'] = 'Transaction History',
    ['transaction_id'] = 'Transaction ID',
    ['transaction_type'] = 'Type',
    ['transaction_amount'] = 'Amount',
    ['transaction_date'] = 'Date',
    ['transaction_from'] = 'From',
    ['transaction_to'] = 'To',
    ['filter_all'] = 'All',
    ['filter_deposits'] = 'Deposits',
    ['filter_withdrawals'] = 'Withdrawals',
    ['filter_transfers'] = 'Transfers',
    
    -- Transaction types
    ['type_deposit'] = 'Deposit',
    ['type_withdraw'] = 'Withdrawal',
    ['type_transfer'] = 'Transfer',
    ['type_loan_payment'] = 'Loan Payment',
    ['type_interest'] = 'Interest',
    ['type_fee'] = 'Fee',
    ['type_investment'] = 'Investment',
    ['type_salary'] = 'Salary',
    
    -- ============================================================================
    -- CARDS
    -- ============================================================================
    ['my_cards'] = 'My Cards',
    ['create_card'] = 'Create Card',
    ['card_number'] = 'Card Number',
    ['card_type'] = 'Card Type',
    ['card_holder'] = 'Card Holder',
    ['expiry_date'] = 'Expiry Date',
    ['cvv'] = 'CVV',
    ['daily_limit'] = 'Daily Limit',
    ['daily_spent'] = 'Spent Today',
    ['card_status'] = 'Status',
    ['card_active'] = 'Active',
    ['card_blocked'] = 'Blocked',
    ['card_expired'] = 'Expired',
    ['block_card'] = 'Block Card',
    ['unblock_card'] = 'Unblock Card',
    ['delete_card'] = 'Delete Card',
    ['standard_card'] = 'Standard Card',
    ['gold_card'] = 'Gold Card',
    ['platinum_card'] = 'Platinum Card',
    ['enter_pin'] = 'Enter PIN',
    ['set_pin'] = 'Set PIN',
    ['confirm_pin'] = 'Confirm PIN',
    ['unblock_card'] = 'Unblock Card',
    ['visit_bank_to_unblock'] = 'This card is blocked. Please visit a bank branch to unblock it in person.',
    ['verification_protocol'] = 'Initiating verification protocol...',
    ['scanning_id'] = 'Scanning Citizen ID...',
    ['identity_confirmed'] = 'Identity confirmed. Access granted.',
    ['set_new_pin'] = 'Set New PIN',
    ['unblock_success'] = 'Card successfully unblocked and new PIN set.',
    ['unblock_failed'] = 'Unblocking failed. Please contact a staff member.',
    ['confirm_lockdown_title'] = 'SYSTEM WARNING',
    ['confirm_lockdown_message'] = 'Do you really want to initiate the EMERGENCY LOCKDOWN protocol for this card? This cannot be undone without visiting the bank.',
    ['execute_lockdown'] = 'INITIATE LOCKDOWN',
    
    -- ============================================================================
    -- LOANS
    -- ============================================================================
    ['my_loans'] = 'My Loans',
    ['apply_loan'] = 'Apply for Loan',
    ['loan_amount'] = 'Loan Amount',
    ['loan_term'] = 'Term',
    ['interest_rate'] = 'Interest Rate',
    ['monthly_payment'] = 'Monthly Payment',
    ['remaining_amount'] = 'Remaining Amount',
    ['next_payment'] = 'Next Payment',
    ['pay_loan'] = 'Pay Loan',
    ['loan_status'] = 'Status',
    ['loan_active'] = 'Active',
    ['loan_paid'] = 'Paid',
    ['loan_defaulted'] = 'Defaulted',
    ['credit_score'] = 'Credit Score',
    ['term_short'] = '1 Week',
    ['term_medium'] = '1 Month',
    ['term_long'] = '3 Months',
    
    -- Credit Score Breakdown
    ['score_breakdown_title'] = 'Credit Score Details',
    ['score_breakdown_calculation'] = '📊 Score Calculation',
    ['score_breakdown_tips'] = '💡 Improvement Tips',
    ['score_breakdown_base'] = 'Base Score',
    ['score_breakdown_completed'] = 'Completed Loans',
    ['score_breakdown_wealth'] = 'Wealth (Bank + Cash)',
    ['score_breakdown_no_missed'] = 'No Missed Payments',
    ['score_breakdown_long_history'] = 'Long History (>5 Loans)',
    ['score_breakdown_active_loans'] = 'Active Loans',
    ['score_breakdown_defaults'] = 'Defaulted Loans',
    ['score_breakdown_missed_payments'] = 'Missed Payments',
    ['score_breakdown_recent_apps'] = 'Recent Applications (7d)',
    ['score_breakdown_debt_ratio'] = 'Debt > Wealth',
    ['score_breakdown_spam'] = 'Spam Penalty',
    ['score_breakdown_low_wealth'] = 'Low Wealth (<10k)',
    
    -- Credit Score Ratings
    ['score_rating_excellent'] = '⭐ Excellent',
    ['score_rating_good'] = '✅ Good',
    ['score_rating_fair'] = '⚠️ Fair',
    ['score_rating_sufficient'] = '⚡ Sufficient',
    ['score_rating_poor'] = '❌ Poor',
    
    -- Improvement Tips
    ['tip_build_wealth'] = 'Build up wealth (Bank + Cash)',
    ['tip_pay_loans'] = 'Pay off active loans',
    ['tip_avoid_missed'] = 'Avoid missed payments',
    ['tip_wait_applications'] = 'Wait between loan applications',
    ['tip_reduce_debt'] = 'Reduce your debt',
    ['tip_save_money'] = 'Save more money (>50k for bonus)',
    ['tip_complete_loans'] = 'Successfully complete loans',
    
    -- ============================================================================
    -- INVESTMENTS
    -- ============================================================================
    ['investments'] = 'Investments',
    ['my_portfolio'] = 'My Portfolio',
    ['stocks'] = 'Stocks',
    ['crypto'] = 'Cryptocurrency',
    ['buy'] = 'Buy',
    ['sell'] = 'Sell',
    ['symbol'] = 'Symbol',
    ['company'] = 'Company',
    ['price'] = 'Price',
    ['change'] = 'Change',
    ['shares'] = 'Shares',
    ['total_value'] = 'Total Value',
    ['profit_loss'] = 'Profit/Loss',
    ['buy_price'] = 'Buy Price',
    ['current_price'] = 'Current Price',
    ['quantity'] = 'Quantity',
    
    -- ============================================================================
    -- NOTIFICATIONS
    -- ============================================================================
    ['notif_deposit_success'] = 'Successfully deposited %s',
    ['notif_withdraw_success'] = 'Successfully withdrew %s',
    ['notif_transfer_success'] = 'Successfully transferred %s to %s',
    ['notif_transfer_received'] = 'You received %s from %s',
    ['notif_card_created'] = 'Card successfully created',
    ['notif_card_blocked'] = 'Card has been blocked',
    ['notif_card_unblocked'] = 'Card has been unblocked',
    ['notif_loan_approved'] = 'Loan has been approved',
    ['notif_loan_paid'] = 'Loan payment successful',
    ['notif_investment_bought'] = 'Bought %s %s',
    ['notif_investment_sold'] = 'Sold %s %s',
    
    -- ============================================================================
    -- ERRORS
    -- ============================================================================
    ['error_invalid_amount'] = 'Invalid amount',
    ['error_insufficient_funds'] = 'Insufficient funds',
    ['error_insufficient_cash'] = 'Insufficient cash',
    ['error_amount_too_low'] = 'Amount too low',
    ['error_amount_too_high'] = 'Amount too high',
    ['error_invalid_recipient'] = 'Invalid recipient',
    ['error_recipient_not_found'] = 'Recipient not found',
    ['error_same_account'] = 'Cannot transfer to yourself',
    ['error_account_frozen'] = 'Account is frozen',
    ['error_daily_limit'] = 'Daily Loan Limit reached (Max 1 per day)',
    ['error_max_accounts'] = 'Maximum number of accounts reached',
    ['error_max_loans'] = 'Maximum number of loans reached',
    ['error_invalid_pin'] = 'Invalid PIN',
    ['error_pin_mismatch'] = 'PINs do not match',
    ['error_card_blocked'] = 'Card is blocked',
    ['error_too_many_attempts'] = 'Too many attempts. Card has been blocked.',
    ['error_generic'] = 'An error occurred',
    ['error_must_visit_pacific_bank'] = 'Security Block Active. Please visit Pacific Standard Bank for identity verification.',
    ['error_not_at_bank'] = 'For security reasons, this action must be performed at a bank branch.',
    ['error_rate_limit'] = 'Too many requests. Please wait a moment.',
    ['error_no_card'] = 'You need a credit card to use the ATM',
    ['error_withdraw_limit'] = 'Withdrawal limit exceeded for this card',
    ['error_invalid_card'] = 'Invalid card or unauthorized access',
    ['error_system_offline'] = 'Banking servers are currently OFFLINE (Hack/Maintenance). Please try again later.',
    ['error_card_type_exists'] = 'You already own a card of this type.',
    ['error_card_type_blocked'] = 'You have a blocked card of this type. Please unblock it first.',
    ['error_cooldown'] = 'Please wait a moment',
    
    -- NEW: Ultra-Strict Loan Errors
    ['error_loan_daily_limit'] = 'You have already applied for a loan today. Only 1 loan per 24 hours allowed!',
    ['error_loan_weekly_limit'] = 'You have reached the weekly limit. Maximum 2 active loans per 7 days!',
    ['error_low_credit_score'] = 'Your credit score is too low. Build up wealth first!',

    -- Additional UI keys
    ['no_cards'] = 'No cards available. Create your first card!',
    ['no_loans'] = 'No active loans',
    ['account_created'] = 'Account successfully created',
    
    -- Card Creation UI
    ['card_standard'] = 'Standard',
    ['card_gold'] = 'Gold',
    ['card_platinum'] = 'Platinum',
    ['limit'] = 'Limit',
    ['fee'] = 'Fee',
    ['set_pin_message'] = 'Set 4-digit PIN',

    -- Loan System
    ['credit_score_desc'] = 'Your score determines loan interest rates and limits. Repay loans on time!',
    ['score_excellent'] = 'Excellent',
    ['score_good'] = 'Good',
    ['score_fair'] = 'Fair',
    ['score_poor'] = 'Poor',

    -- Missing Locales
    ['no_savings'] = 'No savings accounts. Create your first savings book!',
    ['no_business'] = 'No business accounts. Create your first business account!',
    ['create_savings'] = 'Create Savings',
    ['create_business'] = 'Create Business',
    ['enter_account_name'] = 'Enter Account Name',
    ['create'] = 'Create',
    
    -- New Loan Keys
    ['total_repayment'] = 'Total',
    ['interest'] = 'Interest',
    ['tip_improve_score'] = 'TIP: Repay loans regularly and keep your account positive (> $100k) to improve your score!',
    
    -- Auto-Pay
    ['auto_pay'] = 'Auto-Pay',
    ['auto_pay_enabled'] = 'Auto-Pay enabled',
    ['auto_pay_disabled'] = 'Auto-Pay disabled',
    ['auto_pay_success'] = 'Automatic payment successful',
    ['auto_pay_failed'] = 'Auto-Pay failed (Insufficient funds)',
    ['auto_pay_warning'] = 'Warning: Insufficient funds for next Auto-Pay!',
    ['auto_pay_warning_desc'] = 'Your balance is too low for the automatic payment tomorrow. Please deposit funds!',
    
    -- Emergency Loan
    ['emergency_loan'] = 'Emergency Loan',
    ['emergency_loan_title'] = '🚨 Emergency Loan',
    ['emergency_loan_desc'] = 'Instant small loan without credit check',
    ['emergency_loan_warning'] = 'WARNING: High Interest (30%)! For emergencies only!',
    ['emergency_loan_available'] = 'Available',
    ['emergency_loan_cooldown'] = 'Available in',
    ['emergency_loan_apply'] = 'Apply for Emergency Loan',
    ['emergency_loan_amount'] = 'Amount ($500 - $2,000)',
    ['emergency_loan_instant'] = 'Instant Payout',
    ['emergency_loan_high_interest'] = 'High Interest',
    ['emergency_loan_success'] = 'Emergency Loan approved!',
    
    -- Loan Approval
    ['loan_pending'] = 'Pending',
    ['loan_submitted'] = 'Loan Application Submitted',
    ['loan_approved'] = 'Loan Approved!',
    ['loan_approval_time'] = 'Approval in approx.',
    ['loan_pending_desc'] = 'Your application is being reviewed',
    ['status_pending'] = '🕐 Pending',
    ['status_active'] = '🟢 Active',

    -- ============================================================================
    -- CARD SECURITY & BLOCKING
    -- ============================================================================
    ['security_modal_block_title'] = 'Block Card?',
    ['security_modal_unblock_title'] = 'Unblock Card?',
    ['security_warning_block'] = 'Security Warning: This card will be immediately blocked for all transactions. You can unblock it later.',
    ['security_warning_unblock'] = 'Identity confirmed. Do you want to lift the block on this card?',
    ['btn_block_confirm'] = 'YES, BLOCK',
    ['btn_unblock_confirm'] = 'YES, UNBLOCK',
    ['anim_system_lockdown'] = 'SYSTEM LOCKDOWN',
    ['anim_access_granted'] = 'ACCESS GRANTED',
    ['anim_protocol_suspended'] = 'CARD PROTOCOL: SUSPENDED',
    ['anim_biometric_complete'] = 'BIOMETRIC VERIFICATION: OK',

    -- Ultra Mode Process Window (Block)
    ['process_block_title'] = "SYSTEM LOCKDOWN",
    ['process_step_init_lock'] = "Initiating System Lock...",
    ['process_step_encrypt'] = "Encrypting Access Data...",
    ['process_step_disable'] = "Disabling Transactions...",
    ['process_step_isolate'] = "Isolating Account...",
    ['process_complete_block'] = "CARD BLOCKED",

    -- Ultra Mode Process Window (Unblock)
    ['process_unblock_title'] = "SYSTEM OVERRIDE",
    ['process_step_connect'] = "Connecting to Mainframe...",
    ['process_step_verify'] = "Verifying Biometrics...",
    ['process_step_decrypt'] = "Decrypting Database...",
    ['process_step_restore'] = "Reactivating Services...",
    ['process_complete_unblock'] = "CARD UNBLOCKED",
    
    -- Card Creation Status
    ['card_creating'] = 'Creating card...',

    -- Admin / System Messages
    ['market_init_title'] = 'Market Initialization',
    ['market_init_stocks'] = '%d stocks initialized',
    ['market_init_crypto'] = '%d cryptocurrencies initialized',
    ['news_event_triggered'] = 'News event triggered manually',
    ['crash_event_triggered'] = '🚨 MARKET CRASH triggered! All prices are plummeting!',
    ['crash_event_not_found'] = 'Error: Crash event not found in config',
    ['system_online_title'] = 'Banking System',
    ['system_online'] = 'Bank servers are now ONLINE',
    ['system_offline'] = 'Bank servers are now OFFLINE (Maintenance/Hack)',
    ['usage_bankstatus'] = 'Usage: /bankstatus [true/false]',
    
    -- Bank Server System
    ['bank_server_offline'] = 'Bank server offline',
    ['bank_server_online'] = 'Bank server online',
    ['bank_server_restored'] = 'System restored',
    ['bank_server_back_online'] = 'All banking services are available again',
    ['bank_server_offline_manual'] = 'Server manually taken offline',
    ['bank_server_set_offline'] = 'Server offline: %s for %s minutes',
    ['usage_bankserver'] = 'Usage: /bankserver [online|offline|status|hack|maintenance|power_outage|ddos|seized] [Minutes]',
    
    -- Hack System
    ['hack_disabled'] = 'Bank hacking is disabled',
    ['hack_cooldown'] = 'Hack cooldown active. %d minutes remaining',
    ['server_already_offline'] = 'Server is already offline',
    ['not_enough_police'] = 'Not enough police online (Min: %d)',
    ['missing_hack_item'] = 'You need a hacker laptop',
    ['wrong_location'] = 'You must be in the server room',
    ['hack_reward'] = 'Hack successful! +€%s dirty money',
    ['hack_failed'] = 'Hack failed!',
    ['bank_server_hacked_title'] = '🚨 SECURITY BREACH',
    ['bank_server_hacked_desc'] = 'Bank servers have been compromised! All services offline.',
    ['police_alert_title'] = '🚨 ALERT',
    ['police_alert_bank_hack'] = 'Suspicious activity in bank server room!',
    ['hack_job_blacklisted'] = 'You cannot do this (Job Blacklisted).',
    ['bank_server_restored_success'] = 'System successfully restored.',
    ['restore_system'] = 'Restore System',
    ['reboot_system_progress'] = 'System Reboot...',
    ['hack_in_progress'] = 'Transferring Data...',
    ['hack_transfer_complete'] = 'Transfer Complete!',
    ['hack_bank_server'] = 'Hack Server',
    ['restore_failed'] = 'System Restore Failed!',
    ['error_mgc_missing'] = 'Error: MGC resource not found',
    ['accessing_network'] = 'Accessing Network...',
    ['firewall_breach'] = 'Breaching Firewall...',
    ['accessing_kernel'] = 'Accessing Mainframe...',
    ['hack_stage_complete'] = 'Stage {stage}/{total} Complete!',
    ['hack_stage_progress'] = 'Analyzing Security Protocols...',
    ['error_psui_missing'] = 'Error: ps-ui resource not found',
    ['error_invalid_provider'] = 'Error: Invalid minigame configuration',
    ['no_permission'] = 'No permission.',
    
    -- Offline Reasons
    ['reason_hack'] = 'Security Breach',
    ['reason_maintenance'] = 'Maintenance',
    ['reason_power_outage'] = 'Power Outage',
    ['reason_ddos'] = 'DDoS Attack',
    ['reason_seized'] = 'Government Seizure',
    
    -- Card System
    ['card_system_disabled'] = 'Card system is disabled',
    
    -- Multi-Account System
    ['account_type_personal'] = 'Personal Account',
    ['account_type_business'] = 'Business Account',
    ['account_type_savings'] = 'Savings Account',
    ['switch_account'] = 'Switch Account',
    ['select_account'] = 'Select Account',
    ['creation_fee'] = 'Creation Fee',
    ['business_accounts_disabled'] = 'Business accounts are disabled',
    ['savings_accounts_disabled'] = 'Savings accounts are disabled',
    ['invalid_account_type'] = 'Invalid account type',
    ['creation_failed'] = 'Account creation failed',
    ['active_account'] = 'Active Account',
    ['account_not_empty'] = 'Account must be empty (0.00 €)',
    ['account_deleted'] = 'Account successfully deleted',
    ['delete_account'] = 'Delete Account',
    ['account_not_found'] = 'Account not found',
    ['error_not_owner'] = 'You are not the owner of this account',
    ['cannot_delete_personal'] = 'Personal account cannot be deleted',
    
    -- Card Printing
    ['print_card'] = 'Print Card',
    ['print_progress'] = 'Printing Card...',
    ['print_success'] = 'Card successfully printed!',
    ['print_error'] = 'Printing Error',
    ['error_already_have_physical_card'] = 'You already possess this card physically!',
    ['error_inventory_full'] = 'Inventory full',
    ['error_feature_disabled'] = 'Feature disabled',

    -- ============================================================================
    -- LOCKERS (NUI)
    -- ============================================================================
    ['lockers.title'] = 'Lockers',
    ['lockers.my_locker'] = 'My Locker',
    ['lockers.locker_id'] = 'Locker ID',
    ['lockers.status'] = 'Status',
    ['lockers.expires'] = 'Expires on',
    ['lockers.change_pin'] = 'Change PIN',
    ['lockers.new_pin'] = 'New PIN (4 digits)',
    ['lockers.extend_rent'] = 'Extend Rent',
    ['lockers.rent_new'] = 'Rent New Locker',
    ['lockers.rent_btn'] = 'Rent',
    ['lockers.open'] = 'Open',
    ['lockers.raid'] = 'Break Open',
    ['lockers.active'] = 'ACTIVE',
    ['lockers.expired'] = 'EXPIRED',
    ['lockers.confirm_rent'] = 'Do you want to rent a locker for {price}?',
    ['lockers.rent_success'] = 'Locker successfully rented',
    ['lockers.rent_failed'] = 'Renting failed',
    ['lockers.access_denied'] = 'Access denied',
    ['lockers.pin_changed'] = 'PIN successfully changed',
    ['lockers.cancel_btn'] = 'Cancel',
    ['lockers.cancel_confirm_title'] = 'Cancel Locker?',
    ['lockers.cancel_confirm_desc'] = 'Do you really want to cancel your locker? You will receive a prorated refund for the remaining days.',
    ['lockers.cancel_success'] = 'Locker canceled! Refund: €{refund}',
    ['lockers.cancel_failed'] = 'Cancellation failed',
    ['lockers.locker_not_empty'] = 'The locker must be empty to cancel it!',
    ['lockers.locker_not_found'] = 'Locker not found',
    ['lockers.not_owner'] = 'You are not the owner of this locker'
}
