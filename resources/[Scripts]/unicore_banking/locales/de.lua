-- ============================================================================
-- UniCore Banking - German Locale
-- ============================================================================

Locales = Locales or {}

Locales['de'] = {
    -- ============================================================================
    -- GENERAL
    -- ============================================================================
    ['banking'] = 'Banking',
    ['bank'] = 'Bank',
    ['atm'] = 'Geldautomat',
    ['open_banking'] = 'Banking öffnen',
    ['close'] = 'Schließen',
    ['confirm'] = 'Bestätigen',
    ['cancel'] = 'Abbrechen',
    ['card_order_fee'] = 'Kartengebühr',
    ['back'] = 'Zurück',
    ['next'] = 'Weiter',
    ['loading'] = 'Lädt...',
    ['success'] = 'Erfolg',
    ['error'] = 'Fehler',
    ['warning'] = 'Warnung',
    ['connecting_server'] = 'Verbindung zum System wird hergestellt...',
    ['secure_connection'] = 'Sichere Verbindung wird aufgebaut...',
    ['authenticating'] = 'Identität wird verifiziert...',
    ['select_card'] = 'Karte auswählen',
    ['verifying_pin'] = 'PIN wird geprüft...',
    ['daily_limit'] = 'Tageslimit (Verfügbar)',
    ['withdraw_limit'] = 'Max. pro Transaktion',

    -- ============================================================================
    -- NAVIGATION
    -- ============================================================================
    ['nav_dashboard'] = 'Übersicht',
    ['nav_accounts'] = 'Konten',
    ['nav_transfer'] = 'Überweisung',
    ['nav_transactions'] = 'Transaktionen',
    ['nav_cards'] = 'Karten',
    ['nav_loans'] = 'Kredite',
    ['nav_investments'] = 'Investitionen',
    ['nav_settings'] = 'Einstellungen',

    -- ============================================================================
    -- DASHBOARD
    -- ============================================================================
    ['welcome'] = 'Willkommen, %s',
    ['total_balance'] = 'Gesamtguthaben',
    ['cash_balance'] = 'Bargeld',
    ['bank_balance'] = 'Bankkonto',
    ['crypto_balance'] = 'Kryptowährung',
    ['quick_actions'] = 'Schnellaktionen',
    ['recent_transactions'] = 'Letzte Transaktionen',
    ['no_transactions'] = 'Keine Transaktionen vorhanden',

    -- ============================================================================
    -- ACCOUNTS
    -- ============================================================================
    ['my_accounts'] = 'Meine Konten',
    ['account_type'] = 'Kontotyp',
    ['account_number'] = 'Kontonummer',
    ['account_balance'] = 'Kontostand',
    ['account_status'] = 'Status',
    ['create_account'] = 'Konto erstellen',
    ['personal_account'] = 'Privatkonto',
    ['business_account'] = 'Geschäftskonto',
    ['savings_account'] = 'Sparkonto',
    ['account_active'] = 'Aktiv',
    ['account_frozen'] = 'Gesperrt',
    ['account_closed'] = 'Geschlossen',

    -- Account Creation
    ['welcome_to_bank'] = 'Willkommen bei UniCore Bank',
    ['choose_account_type'] = 'Wählen Sie Ihren gewünschten Kontotyp',
    ['account_name'] = 'Kontoname',
    ['account_name_placeholder'] = 'z.B. Mein Girokonto',
    ['account_name_hint'] = 'Mindestens 3 Zeichen, maximal 30 Zeichen',
    ['account_name_too_short'] = 'Zu kurz! Mindestens 3 Zeichen erforderlich',
    ['account_name_valid'] = 'Perfekt! Dieser Name ist verfügbar',
    ['keyboard_hint'] = 'Tipp: Nutze',
    ['keyboard_hint_arrows'] = 'zum Wechseln zwischen Kontotypen',
    ['creating_account'] = 'Erstelle Konto...',
    ['account_created_success'] = 'Erfolgreich!',

    -- Account Types
    ['account_personal'] = 'Girokonto',
    ['account_personal_subtitle'] = 'Privat',
    ['account_personal_desc'] = 'Für den täglichen Zahlungsverkehr',
    ['account_savings'] = 'Sparbuch',
    ['account_savings_subtitle'] = 'Sparen',
    ['account_savings_desc'] = 'Mit attraktiven Zinsen',
    ['account_business'] = 'Geschäftskonto',
    ['account_business_subtitle'] = 'Business',
    ['account_business_desc'] = 'Für Ihr Unternehmen',
    ['fixed_deposit_name'] = 'Festgeld (%s Tage)',

    -- Account Badges
    ['badge_popular'] = 'Beliebt',
    ['badge_recommended'] = 'Empfohlen',

    -- Account Benefits
    ['benefit_free'] = 'Kostenlos',
    ['benefit_instant'] = 'Sofortige Verfügbarkeit',
    ['benefit_online'] = 'Online Banking',
    ['benefit_interest'] = '2% Zinsen p.a.',
    ['benefit_monthly'] = 'Monatliche Auszahlung',
    ['benefit_secure'] = 'Sicher',
    ['benefit_business'] = 'Firmen-Features',
    ['benefit_multiuser'] = 'Mehrere Nutzer',
    ['benefit_accounting'] = 'Buchhaltung',

    -- Account Limits
    ['limit_unlimited'] = 'Unbegrenzt',
    ['limit_up_to'] = 'Bis %s',

    -- ============================================================================
    -- DEPOSIT / WITHDRAW
    -- ============================================================================
    ['deposit'] = 'Einzahlen',
    ['withdraw'] = 'Auszahlen',
    ['amount'] = 'Betrag',
    ['enter_amount'] = 'Betrag eingeben',
    ['deposit_cash'] = 'Bargeld einzahlen',
    ['withdraw_cash'] = 'Bargeld auszahlen',
    ['available_cash'] = 'Verfügbares Bargeld',
    ['available_bank'] = 'Verfügbares Bankguthaben',

    -- ============================================================================
    -- TRANSFER
    -- ============================================================================
    ['transfer'] = 'Überweisung',
    ['transfer_money'] = 'Geld überweisen',
    ['recipient'] = 'Empfänger',
    ['recipient_id'] = 'Empfänger ID',
    ['recipient_account'] = 'Empfängerkonto',
    ['description'] = 'Verwendungszweck',
    ['transfer_fee'] = 'Überweisungsgebühr',
    ['total_amount'] = 'Gesamtbetrag',
    ['send_money'] = 'Geld senden',

    -- ============================================================================
    -- TRANSACTIONS
    -- ============================================================================
    ['transaction_history'] = 'Transaktionsverlauf',
    ['transaction_id'] = 'Transaktions-ID',
    ['transaction_type'] = 'Typ',
    ['transaction_amount'] = 'Betrag',
    ['transaction_date'] = 'Datum',
    ['transaction_from'] = 'Von',
    ['transaction_to'] = 'An',
    ['filter_all'] = 'Alle',
    ['filter_deposits'] = 'Einzahlungen',
    ['filter_withdrawals'] = 'Auszahlungen',
    ['filter_transfers'] = 'Überweisungen',

    -- Transaction types
    ['type_deposit'] = 'Einzahlung',
    ['type_withdraw'] = 'Auszahlung',
    ['type_transfer'] = 'Überweisung',
    ['type_loan_payment'] = 'Kreditrate',
    ['type_interest'] = 'Zinsen',
    ['type_fee'] = 'Gebühr',
    ['type_investment'] = 'Investition',
    ['type_salary'] = 'Gehalt',

    -- ============================================================================
    -- CARDS
    -- ============================================================================
    ['my_cards'] = 'Meine Karten',
    ['create_card'] = 'Karte erstellen',
    ['card_number'] = 'Kartennummer',
    ['card_type'] = 'Kartentyp',
    ['card_holder'] = 'Karteninhaber',
    ['expiry_date'] = 'Gültig bis',
    ['cvv'] = 'CVV',
    ['daily_limit'] = 'Tageslimit',
    ['daily_spent'] = 'Heute ausgegeben',
    ['card_status'] = 'Status',
    ['card_active'] = 'Aktiv',
    ['card_blocked'] = 'Gesperrt',
    ['card_expired'] = 'Abgelaufen',
    ['block_card'] = 'Karte sperren',
    ['unblock_card'] = 'Karte entsperren',
    ['delete_card'] = 'Karte löschen',
    ['standard_card'] = 'Standard Karte',
    ['gold_card'] = 'Gold Karte',
    ['platinum_card'] = 'Platinum Karte',
    ['enter_pin'] = 'PIN eingeben',
    ['set_pin'] = 'PIN festlegen',
    ['confirm_pin'] = 'PIN bestätigen',
    ['unblock_card'] = 'Karte entsperren',
    ['visit_bank_to_unblock'] =
    'Diese Karte ist gesperrt. Bitte besuchen Sie eine Bankfiliale, um sie persönlich zu entsperren.',
    ['verification_protocol'] = 'Identitätsprüfung einleiten...',
    ['scanning_id'] = 'Scanne Citizen ID...',
    ['identity_confirmed'] = 'Identität bestätigt. Zugriff gewährt.',
    ['set_new_pin'] = 'Neue PIN festlegen',
    ['unblock_success'] = 'Karte erfolgreich entsperrt und neue PIN gespeichert.',
    ['unblock_failed'] = 'Entsperrung fehlgeschlagen. Bitte wenden Sie sich an einen Mitarbeiter.',
    ['confirm_lockdown_title'] = 'SYSTEMWARNUNG',
    ['confirm_lockdown_message'] =
    'Möchten Sie das NOTFALL-SPERRPROTOKOLL für diese Karte wirklich einleiten? Dies kann nicht rückgängig gemacht werden, ohne die Bank aufzusuchen.',
    ['execute_lockdown'] = 'SPERRE EINLEITEN',

    -- ============================================================================
    -- LOANS
    -- ============================================================================
    ['my_loans'] = 'Meine Kredite',
    ['apply_loan'] = 'Kredit beantragen',
    ['loan_amount'] = 'Kreditbetrag',
    ['loan_term'] = 'Laufzeit',
    ['interest_rate'] = 'Zinssatz',
    ['monthly_payment'] = 'Monatliche Rate',
    ['remaining_amount'] = 'Restbetrag',
    ['next_payment'] = 'Nächste Zahlung',
    ['pay_loan'] = 'Kredit abbezahlen',
    ['loan_status'] = 'Status',
    ['loan_active'] = 'Aktiv',
    ['loan_paid'] = 'Abbezahlt',
    ['loan_defaulted'] = 'Ausgefallen',
    ['credit_score'] = 'Kreditwürdigkeit',
    ['term_short'] = '1 Woche',
    ['term_medium'] = '1 Monat',
    ['term_long'] = '3 Monate',

    -- Credit Score Breakdown
    ['score_breakdown_title'] = 'Credit Score Details',
    ['score_breakdown_calculation'] = '📊 Score-Berechnung',
    ['score_breakdown_tips'] = '💡 Tipps zur Verbesserung',
    ['score_breakdown_base'] = 'Basis-Score',
    ['score_breakdown_completed'] = 'Abbezahlte Kredite',
    ['score_breakdown_wealth'] = 'Vermögen (Bank + Cash)',
    ['score_breakdown_no_missed'] = 'Keine verpassten Zahlungen',
    ['score_breakdown_long_history'] = 'Lange Historie (>5 Kredite)',
    ['score_breakdown_active_loans'] = 'Aktive Kredite',
    ['score_breakdown_defaults'] = 'Ausgefallene Kredite',
    ['score_breakdown_missed_payments'] = 'Verpasste Zahlungen',
    ['score_breakdown_recent_apps'] = 'Kürzliche Anträge (7d)',
    ['score_breakdown_debt_ratio'] = 'Schulden > Vermögen',
    ['score_breakdown_spam'] = 'Spam-Penalty',
    ['score_breakdown_low_wealth'] = 'Niedriges Vermögen (<10k)',

    -- Credit Score Ratings
    ['score_rating_excellent'] = '⭐ Ausgezeichnet',
    ['score_rating_good'] = '✅ Gut',
    ['score_rating_fair'] = '⚠️ Befriedigend',
    ['score_rating_sufficient'] = '⚡ Ausreichend',
    ['score_rating_poor'] = '❌ Ungenügend',
    ['score_rating_needs_improvement'] = '🔨 Verbesserungswürdig',

    -- Improvement Tips
    ['tip_build_wealth'] = 'Baue Vermögen auf (Bank + Cash)',
    ['tip_pay_loans'] = 'Bezahle aktive Kredite ab',
    ['tip_avoid_missed'] = 'Vermeide verpasste Zahlungen',
    ['tip_wait_applications'] = 'Warte zwischen Kreditanträgen',
    ['tip_reduce_debt'] = 'Reduziere deine Schulden',
    ['tip_save_money'] = 'Spare mehr Geld (>50k für Bonus)',
    ['tip_complete_loans'] = 'Bezahle Kredite erfolgreich ab',

    -- ============================================================================
    -- INVESTMENTS
    -- ============================================================================
    ['investments'] = 'Investitionen',
    ['my_portfolio'] = 'Mein Portfolio',
    ['stocks'] = 'Aktien',
    ['crypto'] = 'Kryptowährungen',
    ['buy'] = 'Kaufen',
    ['sell'] = 'Verkaufen',
    ['symbol'] = 'Symbol',
    ['company'] = 'Unternehmen',
    ['price'] = 'Preis',
    ['change'] = 'Änderung',
    ['shares'] = 'Anteile',
    ['total_value'] = 'Gesamtwert',
    ['profit_loss'] = 'Gewinn/Verlust',
    ['buy_price'] = 'Kaufpreis',
    ['current_price'] = 'Aktueller Preis',
    ['quantity'] = 'Anzahl',

    -- ============================================================================
    -- NOTIFICATIONS
    -- ============================================================================
    ['notif_deposit_success'] = 'Erfolgreich %s eingezahlt',
    ['notif_withdraw_success'] = 'Erfolgreich %s abgehoben',
    ['notif_transfer_success'] = 'Erfolgreich %s an %s überwiesen',
    ['notif_transfer_received'] = 'Du hast %s von %s erhalten',
    ['notif_card_created'] = 'Karte erfolgreich erstellt',
    ['notif_card_blocked'] = 'Karte wurde gesperrt',
    ['notif_card_unblocked'] = 'Karte wurde entsperrt',
    ['notif_loan_approved'] = 'Kredit wurde genehmigt',
    ['notif_loan_paid'] = 'Kreditrate wurde bezahlt',
    ['notif_investment_bought'] = '%s %s gekauft',
    ['notif_investment_sold'] = '%s %s verkauft',

    -- ============================================================================
    -- ERRORS
    -- ============================================================================
    ['error_invalid_amount'] = 'Ungültiger Betrag',
    ['error_insufficient_funds'] = 'Nicht genug Guthaben',
    ['error_insufficient_cash'] = 'Nicht genug Bargeld',
    ['error_amount_too_low'] = 'Betrag zu niedrig',
    ['error_amount_too_high'] = 'Betrag zu hoch',
    ['error_invalid_recipient'] = 'Ungültiger Empfänger',
    ['error_recipient_not_found'] = 'Empfänger nicht gefunden',
    ['error_same_account'] = 'Du kannst nicht an dich selbst überweisen',
    ['error_account_frozen'] = 'Konto ist gesperrt',
    ['error_daily_limit'] = 'Tägliches Kreditlimit erreicht (Max. 1 pro Tag)',
    ['error_withdraw_limit'] = 'Auszahlungslimit für diese Karte überschritten',
    ['error_invalid_card'] = 'Ungültige Karte oder unbefugter Zugriff',
    ['error_Suspicious'] = 'Transaktion als verdächtig markiert',
    ['error_system_offline'] = 'Bankserver sind derzeit OFFLINE (Hack/Wartung). Versuchen Sie es später erneut.',
    ['error_max_accounts'] = 'Maximale Anzahl an Konten erreicht',
    ['error_max_loans'] = 'Maximale Anzahl an Krediten erreicht',
    ['error_invalid_pin'] = 'Ungültige PIN',
    ['error_pin_mismatch'] = 'PINs stimmen nicht überein',
    ['error_card_blocked'] = 'Karte ist gesperrt',
    ['error_too_many_attempts'] = 'Zu viele Versuche. Karte wurde gesperrt.',
    ['error_generic'] = 'Ein Fehler ist aufgetreten',
    ['generic_error'] = 'Ein Fehler ist aufgetreten (Server)',
    ['error_rate_limit'] = 'Zu viele Anfragen. Bitte warte einen Moment.',
    ['error_no_card'] = 'Du benötigst eine Kreditkarte, um den Geldautomaten zu nutzen',
    ['error_must_visit_pacific_bank'] =
    'Sicherheits-Sperre aktiv. Bitte besuchen Sie die Pacific Standard Bank für eine Identitätsprüfung.',
    ['error_not_at_bank'] = 'Sie müssen sich für diesen Vorgang aus Sicherheitsgründen in einer Bank befinden.',
    ['error_card_type_exists'] = 'Du besitzt bereits eine Karte dieses Typs.',
    ['error_card_type_blocked'] = 'Du hast eine gesperrte Karte dieses Typs. Bitte entsperre sie zuerst.',
    ['error_cooldown'] = 'Bitte warte einen Moment',

    -- NEW: Ultra-Strict Loan Errors
    ['error_loan_daily_limit'] = 'Du hast bereits heute einen Kredit beantragt. Nur 1 Kredit pro 24 Stunden erlaubt!',
    ['error_loan_weekly_limit'] = 'Du hast das Wochenlimit erreicht. Maximal 2 aktive Kredite pro 7 Tage!',
    ['error_low_credit_score'] = 'Deine Kreditwürdigkeit ist zu niedrig. Baue erst Vermögen auf!',

    -- Additional UI keys
    ['no_cards'] = 'Keine Karten vorhanden. Erstelle deine erste Karte!',
    ['no_loans'] = 'Keine aktiven Kredite',
    ['account_created'] = 'Konto erfolgreich erstellt',

    -- Card Creation UI
    ['card_standard'] = 'Standard',
    ['card_gold'] = 'Gold',
    ['card_platinum'] = 'Platinum',
    ['limit'] = 'Limit',
    ['fee'] = 'Gebühr',
    ['set_pin_message'] = '4-stellige PIN festlegen',

    -- Missing Locales
    ['no_savings'] = 'Keine Sparbücher. Erstelle dein erstes Sparbuch!',
    ['no_business'] = 'Keine Geschäftskonten. Erstelle dein erstes Geschäftskonto!',
    ['create_savings'] = 'Sparbuch erstellen',
    ['create_business'] = 'Geschäftskonto erstellen',
    ['enter_account_name'] = 'Kontoname eingeben',
    ['create'] = 'Erstellen',

    -- Loan System
    ['credit_score'] = 'Kredit-Score',
    ['score_excellent'] = 'Exzellent',
    ['score_good'] = 'Gut',
    ['score_fair'] = 'Ausreichend',
    ['score_poor'] = 'Schlecht',
    ['credit_score_desc'] = 'Dein Score bestimmt Kreditzinsen und Limits. Zahle Kredite pünktlich zurück!',
    ['pay_loan'] = 'Einzahlen / Tilgen',
    ['next_payment'] = 'Nächste Rate',
    ['payment_amount'] = 'Rate',
    ['interval_weekly'] = 'Wöchentlich',
    ['interval_monthly'] = 'Monatlich',
    ['interval_daily'] = 'Täglich',
    ['notif_loan_paid'] = 'Kredit vollständig zurückgezahlt! Dein Score steigt.',
    ['error_amount_too_high'] = 'Gewünschter Betrag übersteigt Kreditlimit (Score zu niedrig)',

    -- New Loan Keys
    ['term_short'] = '1 Woche',
    ['term_medium'] = '1 Monat',
    ['term_long'] = '3 Monate',
    ['total_repayment'] = 'Gesamtbetrag',
    ['interest'] = 'Zinsen',
    ['tip_improve_score'] =
    'TIPP: Zahle Kredite regelmäßig zurück und halte dein Konto im Plus (> $100k), um deinen Score zu verbessern!',

    -- Auto-Pay
    ['auto_pay'] = 'Auto-Zahlung',
    ['auto_pay_enabled'] = 'Auto-Zahlung aktiviert',
    ['auto_pay_disabled'] = 'Auto-Zahlung deaktiviert',
    ['auto_pay_success'] = 'Automatische Zahlung erfolgreich abgebucht',
    ['auto_pay_failed'] = 'Auto-Zahlung fehlgeschlagen (Guthaben zu niedrig)',
    ['auto_pay_warning'] = 'Warnung: Guthaben reicht nicht für die nächste Auto-Zahlung!',
    ['auto_pay_warning_desc'] =
    'Dein Kontostand ist zu niedrig für die automatische Zahlung morgen. Bitte lade dein Konto auf!',

    -- Emergency Loan
    ['emergency_loan'] = 'Notfallkredit',
    ['emergency_loan_title'] = '🚨 Notfallkredit',
    ['emergency_loan_desc'] = 'Schneller Kleinkredit ohne Credit-Check',
    ['emergency_loan_warning'] = 'ACHTUNG: Hohe Zinsen (30%)! Nur für Notfälle!',
    ['emergency_loan_available'] = 'Verfügbar',
    ['emergency_loan_cooldown'] = 'Verfügbar in',
    ['emergency_loan_apply'] = 'Notfallkredit beantragen',
    ['emergency_loan_amount'] = 'Betrag (500€ - 2.000€)',
    ['emergency_loan_instant'] = 'Sofortige Auszahlung',
    ['emergency_loan_high_interest'] = 'Hohe Zinsen',
    ['emergency_loan_success'] = 'Notfallkredit genehmigt!',

    -- Loan Approval
    ['loan_pending'] = 'In Prüfung',
    ['loan_submitted'] = 'Kreditantrag eingereicht',
    ['loan_approved'] = 'Kredit genehmigt!',
    ['loan_approval_time'] = 'Genehmigung in ca.',
    ['loan_pending_desc'] = 'Dein Antrag wird geprüft',
    ['status_pending'] = '🕐 In Prüfung',
    ['status_active'] = '🟢 Aktiv',

    -- ============================================================================
    -- CARD SECURITY & BLOCKING
    -- ============================================================================
    ['security_modal_block_title'] = 'Karte sperren?',
    ['security_modal_unblock_title'] = 'Karte entsperren?',
    ['security_warning_block'] =
    'Sicherheitswarnung: Die Karte wird sofort für alle Transaktionen gesperrt. Du kannst sie später wieder entsperren.',
    ['security_warning_unblock'] = 'Identität bestätigt. Möchtest du die Sperre für diese Karte aufheben?',
    ['btn_block_confirm'] = 'JA, SPERREN',
    ['btn_unblock_confirm'] = 'JA, ENTSPERREN',
    ['anim_system_lockdown'] = 'SYSTEM LOCKDOWN',
    ['anim_access_granted'] = 'ZUGRIFF GEWÄHRT',
    ['anim_protocol_suspended'] = 'KARTENPROTOKOLL: AUSGESETZT',
    ['anim_biometric_complete'] = 'BIOMETRISCHE VERIFIZIERUNG: OK',

    -- Ultra Mode Process Window (Block)
    ['process_block_title'] = 'SYSTEM LOCKDOWN',
    ['process_step_init_lock'] = 'Initialisiere Systemsperre...',
    ['process_step_encrypt'] = 'Verschlüssle Zugriffsdaten...',
    ['process_step_disable'] = 'Deaktiviere Transaktionen...',
    ['process_step_isolate'] = 'Isoliere Konto...',
    ['process_complete_block'] = 'KARTE GESPERRT',

    -- Ultra Mode Process Window (Unblock)
    ['process_unblock_title'] = 'SYSTEM OVERRIDE',
    ['process_step_connect'] = 'Verbinde mit Mainframe...',
    ['process_step_verify'] = 'Verifiziere Biometrie...',
    ['process_step_decrypt'] = 'Entschlüssle Datenbank...',
    ['process_step_restore'] = 'Reaktiviere Dienste...',
    ['process_complete_unblock'] = 'KARTE ENTSPERRT',

    -- Card Creation Status
    ['card_creating'] = 'Karte wird erstellt...',

    -- Admin / System Messages
    ['market_init_title'] = 'Markt-Initialisierung',
    ['market_init_stocks'] = '%d Aktien initialisiert',
    ['market_init_crypto'] = '%d Kryptowährungen initialisiert',
    ['news_event_triggered'] = 'News-Event manuell ausgelöst',
    ['crash_event_triggered'] = '🚨 MARKTCRASH ausgelöst! Alle Preise stürzen ab!',
    ['crash_event_not_found'] = 'Fehler: Crash-Event nicht in Config gefunden',
    ['system_online_title'] = 'Banking System',
    ['system_online'] = 'Bank-Server sind nun ONLINE',
    ['system_offline'] = 'Bank-Server sind nun OFFLINE (Wartung/Hack)',
    ['usage_bankstatus'] = 'Benutzung: /bankstatus [true/false]',

    -- Bank Server System
    ['bank_server_offline'] = 'Bank-Server offline',
    ['bank_server_online'] = 'Bank-Server online',
    ['bank_server_restored'] = 'System wiederhergestellt',
    ['bank_server_back_online'] = 'Alle Bank-Dienste sind wieder verfügbar',
    ['bank_server_offline_manual'] = 'Server manuell offline geschaltet',
    ['bank_server_set_offline'] = 'Server offline: %s für %s Minuten',
    ['usage_bankserver'] =
    'Verwendung: /bankserver [online|offline|status|hack|maintenance|power_outage|ddos|seized] [Minuten]',
    ['bank_server_disabled'] = 'Bank Server System ist in der Config deaktiviert.',

    -- Price Alerts
    ['price_alert_title'] = 'Preis-Alarm',
    ['price_alert_desc'] = 'Ziel €%s erreicht! (Aktuell: €%s)',

    -- Dividends & Interest
    ['dividend_received'] = 'Dividende Erhalten',
    ['notif_interest_paid'] = 'Du hast %s Zinsen erhalten.',

    -- Hack System
    ['hack_disabled'] = 'Bank-Hack ist deaktiviert',
    ['hack_cooldown'] = 'Hack-Cooldown aktiv. Noch %d Minuten',
    ['server_already_offline'] = 'Server ist bereits offline',
    ['not_enough_police'] = 'Nicht genug Polizisten online (Min: %d)',
    ['missing_hack_item'] = 'Du benötigst einen Hacker-Laptop',
    ['wrong_location'] = 'Du musst im Serverraum sein',
    ['hack_reward'] = 'Hack erfolgreich! +€%s Schwarzgeld',
    ['hack_failed'] = 'Hack fehlgeschlagen!',
    ['bank_server_hacked_title'] = '🚨 SICHERHEITSVORFALL',
    ['bank_server_hacked_desc'] = 'Die Bank-Server wurden kompromittiert! Alle Dienste offline.',
    ['police_alert_title'] = '🚨 ALARM',
    ['police_alert_bank_hack'] = 'Verdächtige Aktivität im Bank-Serverraum!',
    ['hack_job_blacklisted'] = 'Du kannst das nicht tun (Job Blacklisted).',
    ['bank_server_restored_success'] = 'System erfolgreich wiederhergestellt.',
    ['restore_system'] = 'System wiederherstellen',
    ['reboot_system_progress'] = 'System Neustart...',
    ['hack_in_progress'] = 'Transferiere Daten...',
    ['hack_transfer_complete'] = 'Transfer abgeschlossen!',
    ['hack_bank_server'] = 'Server hacken',
    ['restore_failed'] = 'System-Wiederherstellung fehlgeschlagen!',
    ['error_mgc_missing'] = 'Fehler: MGC Resource nicht gefunden',
    ['accessing_network'] = 'Verbinde mit Netzwerk...',
    ['firewall_breach'] = 'Firewall wird geknackt...',
    ['accessing_kernel'] = 'Zugriff auf Mainframe...',
    ['hack_stage_complete'] = 'Ebene {stage}/{total} erfolgreich!',
    ['hack_stage_progress'] = 'Analysiere Sicherheits-Protokolle...',
    ['error_psui_missing'] = 'Fehler: PS-UI Resource nicht gefunden',
    ['error_invalid_provider'] = 'Fehler: Ungültige Minigame Konfiguration',
    ['no_permission'] = 'Keine Berechtigung.',

    -- Offline Reasons
    ['reason_hack'] = 'Sicherheitsvorfall',
    ['reason_maintenance'] = 'Wartungsarbeiten',
    ['reason_power_outage'] = 'Stromausfall',
    ['reason_ddos'] = 'DDoS-Angriff',
    ['reason_seized'] = 'Behördliche Beschlagnahme',

    -- Card System
    ['card_system_disabled'] = 'Das Kartensystem ist deaktiviert',

    -- Multi-Account System (Additional)
    ['creation_fee'] = 'Erstellungsgebühr',
    ['max_accounts_reached'] = 'Maximale Anzahl an Konten erreicht',
    ['business_accounts_disabled'] = 'Geschäftskonten sind deaktiviert',
    ['savings_accounts_disabled'] = 'Sparkonten sind deaktiviert',
    ['invalid_account_type'] = 'Ungültiger Kontotyp',
    ['creation_failed'] = 'Kontoerstellung fehlgeschlagen',
    ['account_not_empty'] = 'Konto muss leer sein (0,00 €)',
    ['account_deleted'] = 'Konto erfolgreich gelöscht',
    ['delete_account'] = 'Konto löschen',
    ['account_not_found'] = 'Konto nicht gefunden',
    ['error_not_owner'] = 'Du bist nicht der Besitzer dieses Kontos',
    ['cannot_delete_personal'] = 'Girokonto kann nicht gelöscht werden',

    -- Card Printing
    ['print_card'] = 'Karte drucken',
    ['print_progress'] = 'Drucke Karte...',
    ['print_success'] = 'Karte erfolgreich gedruckt!',
    ['print_error'] = 'Druckfehler',
    ['error_already_have_physical_card'] = 'Du besitzt diese Karte bereits physisch!',
    ['error_inventory_full'] = 'Inventar voll',
    ['error_feature_disabled'] = 'Feature deaktiviert',

    -- ============================================================================
    -- LOCKERS
    -- ============================================================================
    ['lockers'] = 'Schließfächer',
    ['nav_lockers'] = 'Schließfächer',
    ['my_lockers'] = 'Meine Schließfächer',
    ['rent_locker'] = 'Schließfach mieten',
    ['locker_id'] = 'Schließfach-ID',
    ['locker_expires'] = 'Läuft ab am',
    ['locker_pin'] = 'PIN Code',
    ['locker_status'] = 'Status',
    ['locker_active'] = 'Aktiv',
    ['locker_expired'] = 'Abgelaufen',
    ['change_pin'] = 'PIN ändern',
    ['extend_rent'] = 'Miete verlängern',
    ['cancel_rent'] = 'Miete kündigen',
    ['locker_rent_price'] = 'Mietpreis',
    ['locker_rent_duration'] = 'Laufzeit',
    ['rent_confirm_title'] = 'Schließfach mieten?',
    ['rent_confirm_desc'] = 'Möchtest du ein Schließfach für €%s mieten (%d Tage)?',
    ['open_locker'] = 'Schließfach öffnen',
    ['enter_locker_pin'] = 'PIN eingeben',
    ['locker_rented_success'] = 'Schließfach erfolgreich gemietet! Nummer: %s',
    ['locker_renew_success'] = 'Miete erfolgreich verlängert.',
    ['pin_changed_success'] = 'PIN erfolgreich geändert.',
    ['raid_locker'] = 'Schließfach knacken',
    ['raiding_progress'] = 'Breche Schließfach auf...',
    ['raid_failed'] = 'Aufbrechen fehlgeschlagen!',
    ['deposit_item'] = 'Item einlagern',
    ['withdraw_item'] = 'Item entnehmen',
    ['item_count'] = 'Anzahl',

    -- ============================================================================
    -- LOCKERS (NUI)
    -- ============================================================================
    ['lockers.title'] = 'Schließfächer',
    ['lockers.my_locker'] = 'Mein Schließfach',
    ['lockers.locker_id'] = 'Schließfach ID',
    ['lockers.status'] = 'Status',
    ['lockers.expires'] = 'Läuft ab am',
    ['lockers.change_pin'] = 'PIN ändern',
    ['lockers.new_pin'] = 'Neue PIN (4 Ziffern)',
    ['lockers.extend_rent'] = 'Verlängern',
    ['lockers.rent_new'] = 'Neues Schließfach mieten',
    ['lockers.rent_btn'] = 'Mieten',
    ['lockers.open'] = 'Öffnen',
    ['lockers.raid'] = 'Aufbrechen',
    ['lockers.active'] = 'AKTIV',
    ['lockers.expired'] = 'ABGELAUFEN',
    ['lockers.confirm_rent'] = 'Möchtest du ein Schließfach für {price} mieten?',
    ['lockers.rent_success'] = 'Schließfach erfolgreich gemietet',
    ['lockers.rent_failed'] = 'Mieten fehlgeschlagen',
    ['lockers.access_denied'] = 'Zugriff verweigert',
    ['lockers.pin_changed'] = 'PIN erfolgreich geändert',
    ['lockers.cancel_btn'] = 'Kündigen',
    ['lockers.cancel_confirm_title'] = 'Schließfach kündigen?',
    ['lockers.cancel_confirm_desc'] =
    'Möchtest du dein Schließfach wirklich kündigen? Du erhältst eine anteilige Rückerstattung für die verbleibenden Tage.',
    ['lockers.cancel_success'] = 'Schließfach gekündigt! Rückerstattung: {refund}€',
    ['lockers.cancel_failed'] = 'Kündigung fehlgeschlagen',
    ['lockers.locker_not_empty'] = 'Das Schließfach muss leer sein, um es zu kündigen!',
    ['lockers.locker_not_found'] = 'Schließfach nicht gefunden',
    ['lockers.not_owner'] = 'Du bist nicht der Besitzer dieses Schließfachs'
}
