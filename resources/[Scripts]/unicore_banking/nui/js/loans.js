// ============================================================================
// Loans Module - Premium Edition (V11 - Negative Factors Warning)
// ============================================================================


(function () {
    // Private Module State
    let availableOffers = [];
    let selectedLoanOffer = null; // Track selected loan for multi-step process
    let _moduleLoans = [];
    let _creditScoreData = {
        score: 0,
        breakdown: {},
        playerData: {}
    };
    /* Config Constants (Mirrored from server config) */
    const CONFIG = {
        minScore: 450,
        amountPerPoint: 1250,
        maxWealthBonus: 200,      // Config.ScoreWeights.wealth1m
        maxHistoryBonus: 100,     // Approximate visual max (85 base + bonuses) for UI scaling
        maxJobBonus: 60           // Config.ScoreWeights.jobBonuses['doj']
    };

    window.loadLoans = function () {
        console.log('[Loans] Fetching loans data...');
        fetchNUI('getLoans').then(response => {
            console.log('[Loans] Raw response:', JSON.stringify(response));
            let data = response;

            if (data && data.loans && data.loans.creditScore !== undefined) {
                data = data.loans;
            }

            availableOffers = (data && data.offers) || [];
            _moduleLoans = (data && data.loans) || [];
            if (!Array.isArray(_moduleLoans)) {
                if (_moduleLoans && typeof _moduleLoans === 'object') {
                    _moduleLoans = Object.values(_moduleLoans);
                } else {
                    _moduleLoans = [];
                }
            }

            console.log('[Loans] Parsed loans:', JSON.stringify(_moduleLoans));

            _creditScoreData = {
                score: (data && data.creditScore) || 400,
                breakdown: (data && data.scoreBreakdown) || {},
                playerData: (data && data.playerData) || {}
            };

            if (typeof window.currentLoans !== 'undefined') {
                window.currentLoans = _moduleLoans;
            }

            updateCreditScoreWidget(_creditScoreData.score);
            displayLoans(_moduleLoans);

        }).catch(err => {
            console.error('Error loading loans:', err);
        });
    };

    function updateCreditScoreWidget(score) {
        let container = document.getElementById('creditScoreWidget');
        if (!container) return;
        let color = score >= 700 ? '#10B981' : score >= 600 ? '#F59E0B' : '#EF4444';
        let label = score >= 700 ? safeL('credit_score.rating.excellent') : score >= 600 ? safeL('credit_score.rating.good') : safeL('credit_score.rating.needs_improvement');
        const radius = 36;
        const circumference = 2 * Math.PI * radius;
        const offset = circumference - ((score / 850) * circumference);
        container.innerHTML = `
            <div class="glow-hover" style="display: flex; align-items: center; gap: 15px; background: rgba(255,255,255,0.03); padding: 10px 20px; border-radius: 16px; border: 1px solid rgba(255,255,255,0.05); cursor: pointer;"
                 onmouseover="this.style.background='rgba(255,255,255,0.06)'" 
                 onmouseout="this.style.background='rgba(255,255,255,0.03)'"
                 onclick="window.showCreditScoreBreakdown()">
                <div style="position: relative; width: 50px; height: 50px;">
                    <svg width="50" height="50" viewBox="0 0 100 100" style="transform: rotate(-90deg);" class="score-circle-svg">
                        <circle cx="50" cy="50" r="${radius}" fill="none" stroke="rgba(255,255,255,0.1)" stroke-width="8"/>
                        <circle cx="50" cy="50" r="${radius}" fill="none" stroke="${color}" stroke-width="8" stroke-dasharray="${circumference}" stroke-dashoffset="${offset}" stroke-linecap="round"/>
                    </svg>
                    <div style="position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%); font-size: 14px; font-weight: 800; color: white;">${score}</div>
                </div>
                <div style="display: flex; flex-direction: column;">
                    <span style="font-size: 11px; color: rgba(255,255,255,0.5); text-transform: uppercase; letter-spacing: 0.5px;">${safeL('credit_score.title')}</span>
                    <span style="font-size: 15px; font-weight: 700; color: ${color}; letter-spacing: 0.5px;">${label}</span>
                </div>
            </div>
        `;
    }

    window.showCreditScoreBreakdown = function () {
        const score = _creditScoreData.score;
        const bd = _creditScoreData.breakdown || {};
        const pData = _creditScoreData.playerData || {};

        const jobIcons = { 'police': 'fa-shield-alt', 'ambulance': 'fa-user-md', 'mechanic': 'fa-wrench', 'unemployed': 'fa-user-slash', 'taxi': 'fa-taxi', 'realestate': 'fa-home', 'banker': 'fa-university', 'doj': 'fa-gavel' };
        const jobName = pData.jobName || 'unemployed';
        const jobLabel = pData.jobLabel || 'Arbeitslos';
        const jobIcon = jobIcons[jobName] || 'fa-briefcase';

        let factors = [];
        let tips = [];

        // --- FACTOR 1: HISTORY (Max 100 approx) ---
        const historyScore = bd.payment_history_score || 85;
        factors.push({
            label: safeL('credit_score.factors.history') || 'Historie',
            subtext: safeL('credit_score.history_subtitle'),
            stat: `${historyScore} / 100`,
            detail: safeL('credit_score.points'),
            score: historyScore,
            color: historyScore > 80 ? '#10B981' : (historyScore > 50 ? '#F59E0B' : '#EF4444'),
            icon: 'fa-history'
        });
        if (historyScore < 90) tips.push({ icon: 'fa-clock', text: safeL('credit_score.tips_pay_timely') });

        // --- FACTOR 2: JOB (Max 60 per Config) ---
        const jobBonus = bd.job_bonus_score || 0;
        const maxJob = CONFIG.maxJobBonus;
        factors.push({
            label: safeL('credit_score.factors.job') || 'Beruf',
            subtext: jobLabel.length > 20 ? jobLabel.substring(0, 18) + '...' : jobLabel,
            stat: `${jobBonus} / ${maxJob}`,
            detail: safeL('credit_score.bonus_points'),
            score: Math.min(100, Math.max(0, (jobBonus / maxJob) * 100)), // Clamp negative
            color: jobBonus > 0 ? '#3B82F6' : '#EF4444',
            icon: jobIcon
        });
        if (jobBonus <= 0) tips.push({ icon: 'fa-briefcase', text: safeL('credit_score.tips_job').replace('{points}', CONFIG.maxJobBonus) });

        // --- FACTOR 3: WEALTH (Max 200 per Config) ---
        const wealthBonus = bd.wealth_bonus_score || 0;
        const totalWealth = pData.totalWealth || 0;
        const wealthDisplay = totalWealth > 1000000 ? (totalWealth / 1000000).toFixed(1) + 'M€' : (totalWealth / 1000).toFixed(0) + 'k€';
        const maxWealth = CONFIG.maxWealthBonus;

        factors.push({
            label: safeL('credit_score.factors.wealth') || 'Vermögen',
            subtext: `${safeL('credit_score.liquidity')} ${wealthDisplay}`,
            stat: `${wealthBonus} / ${maxWealth}`,
            detail: safeL('credit_score.bonus_points'),
            score: Math.min(100, (wealthBonus / maxWealth) * 100),
            color: wealthBonus > 100 ? '#10B981' : (wealthBonus > 50 ? '#F59E0B' : '#6B7280'),
            icon: 'fa-coins'
        });
        if (wealthBonus < 200) tips.push({ icon: 'fa-piggy-bank', text: safeL('credit_score.tips_wealth').replace('{points}', CONFIG.maxWealthBonus) });

        // --- FACTOR 4: DEBT ---
        const activeLoans = _moduleLoans.filter(l => l.remaining_amount > 0);
        const totalDebt = activeLoans.reduce((sum, l) => sum + parseFloat(l.remaining_amount), 0);
        const debtDisplay = totalDebt > 0 ? formatMoney(totalDebt) : '0€';

        factors.push({
            label: safeL('credit_score.factors.debt') || 'Schulden',
            subtext: `${activeLoans.length} ${safeL('active_loans')}`,
            stat: debtDisplay,
            detail: safeL('loans.remaining_amount'),
            score: activeLoans.length === 0 ? 100 : (activeLoans.length < 3 ? 80 : 40),
            color: activeLoans.length < 3 ? '#8B5CF6' : '#EF4444',
            icon: 'fa-file-invoice-dollar'
        });

        // --- CREDIT CAPACITY ---
        let maxLoanAmount = 0;
        let loanStatus = safeL('loans.status_locked');
        let loanColor = '#EF4444';
        let nextMilestone = CONFIG.minScore;
        let nextPotential = 0;

        if (score >= CONFIG.minScore) {
            maxLoanAmount = (score - CONFIG.minScore) * CONFIG.amountPerPoint;
            loanStatus = safeL('loans.status_available');
            loanColor = '#10B981';
            nextMilestone = (Math.ceil(score / 50) * 50);
            if (nextMilestone <= score) nextMilestone += 50;
            nextPotential = Math.max(0, (nextMilestone - CONFIG.minScore) * CONFIG.amountPerPoint);
        }

        if (score < CONFIG.minScore) tips.unshift({ icon: 'fa-exclamation-triangle', text: safeL('credit_score.tips_score_low').replace('{score}', CONFIG.minScore) });
        const scoreColor = score >= 700 ? '#10B981' : score >= 600 ? '#F59E0B' : '#EF4444';

        // --- NEGATIVE FACTOR ANALYSIS ---
        let negatives = [];
        const negKeys = {
            'spam': safeL('credit_score.negatives.spam'),
            'recentApps': safeL('credit_score.negatives.recent_apps'),
            'defaults': safeL('credit_score.negatives.defaults'),
            'missedPayments': safeL('credit_score.negatives.missed_payments'),
            'activeLoans': safeL('credit_score.negatives.active_loans'),
            'debtRatio': safeL('credit_score.negatives.debt_ratio'),
            'lowWealth': safeL('credit_score.negatives.low_wealth')
        };

        for (const [key, label] of Object.entries(negKeys)) {
            // Check if key exists and is negative
            if (bd[key] !== undefined && bd[key] < 0) {
                negatives.push({ label: label, points: bd[key] });
            }
        }

        // Job Penalty check (special handling)
        if (bd.job_bonus_score < 0) {
            negatives.push({ label: safeL('credit_score.negatives.job_penalty'), points: bd.job_bonus_score });
        }

        const negativeBoxHTML = negatives.length > 0 ? `
            <div class="modal-animate-entry" style="margin-bottom: 20px; background: rgba(239, 68, 68, 0.15); border: 1px solid rgba(239, 68, 68, 0.3); border-radius: 12px; padding: 16px;">
                <div style="font-size: 11px; font-weight: 700; color: #EF4444; text-transform: uppercase; margin-bottom: 8px; display: flex; align-items: center; gap: 8px;">
                    <i class="fas fa-exclamation-circle"></i> ${safeL('common.warning')}
                </div>
                ${negatives.map(n => `
                    <div style="display: flex; justify-content: space-between; align-items: center; font-size: 13px; color: rgba(255,255,255,0.9); margin-bottom: 4px;">
                        <span>${n.label}</span>
                        <span style="font-weight: 700; color: #EF4444;">${n.points} Pkt</span>
                    </div>
                `).join('')}
            </div>
        ` : '';

        // --- RENDER GRID ---
        const factorsGridHTML = `
            <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin-bottom: 24px;">
                ${factors.map((factor, index) => `
                    <div class="factor-item glow-hover" style="animation-delay: ${index * 100}ms; background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.05); border-radius: 16px; padding: 16px; position: relative; overflow: hidden;">
                        <div style="display: flex; justify-content: space-between; margin-bottom: 12px;">
                             <div style="font-size: 11px; text-transform: uppercase; color: rgba(255,255,255,0.4); font-weight: 700;">${factor.label}</div>
                             <i class="fas ${factor.icon}" style="color: ${factor.color}; opacity: 0.8;"></i>
                        </div>
                        
                        <div style="font-size: 18px; font-weight: 800; color: white; margin-bottom: 2px;">${factor.stat}</div>
                        <div style="font-size: 10px; color: rgba(255,255,255,0.5); font-weight: 500;">${factor.detail}</div>
                        <div style="font-size: 10px; color: ${factor.color}; font-weight: 600; margin-top: 2px;">${factor.subtext}</div>

                         <div style="position: absolute; bottom: 0; left: 0; width: 100%; height: 4px; background: rgba(255,255,255,0.05);">
                            <div class="progress-bar-fill" data-width="${factor.score}" style="height: 100%; background: ${factor.color}; width: 0%;"></div>
                         </div>
                    </div>
                `).join('')}
            </div>
        `;

        const capacityHTML = `
            <div class="capacity-card-shimmer modal-animate-entry" style="border: 1px solid rgba(255,255,255,0.06); border-radius: 16px; padding: 24px; margin-bottom: 24px; text-align: center;">
                <div style="font-size: 10px; font-weight: 700; text-transform: uppercase; color: rgba(255,255,255,0.4); letter-spacing: 2px; margin-bottom: 8px;">${safeL('credit_score.max_loan_limit')}</div>
                <div style="font-size: 36px; font-weight: 900; color: ${maxLoanAmount > 0 ? 'white' : 'rgba(255,255,255,0.3)'}; letter-spacing: -1px; text-shadow: 0 0 30px ${loanColor}20;">
                    ${maxLoanAmount > 0 ? formatMoney(maxLoanAmount) : safeL('credit_score.unavailable')}
                </div>
                ${maxLoanAmount > 0 ? `
                    <div style="display: inline-flex; align-items: center; gap: 8px; margin-top: 12px; padding: 6px 16px; background: rgba(255,255,255,0.03); border-radius: 20px; border: 1px solid rgba(255,255,255,0.05);">
                        <i class="fas fa-chart-line" style="color: #3B82F6; font-size: 12px;"></i>
                        <div style="font-size: 11px; color: rgba(255,255,255,0.6);">
                            ${safeL('credit_score.target')}: <span style="color: white; font-weight: 700;">${nextMilestone}</span> (${formatMoney(nextPotential)})
                        </div>
                    </div>
                ` : `<div style="font-size: 11px; color: #EF4444; margin-top: 8px;">Min. Score: ${CONFIG.minScore}</div>`}
            </div>
        `;

        const tipsHTML = tips.length > 0 ? `
            <div class="advisor-box factor-item" style="animation-delay: 400ms; background: linear-gradient(180deg, rgba(59, 130, 246, 0.05) 0%, rgba(59, 130, 246, 0.02) 100%); border: 1px solid rgba(59, 130, 246, 0.1); border-radius: 14px; padding: 16px;">
                <div style="font-size: 10px; font-weight: 800; color: #60A5FA; text-transform: uppercase; margin-bottom: 12px; display: flex; align-items: center; gap: 8px; letter-spacing: 1px;">
                    <i class="fas fa-robot"></i> UniCore Advisor
                </div>
                ${tips.map(tip => `
                    <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 8px; last:margin-bottom:0;">
                         <i class="fas ${tip.icon}" style="font-size: 11px; color: rgba(59, 130, 246, 0.6);"></i>
                         <div style="font-size: 12px; color: rgba(255,255,255,0.7);">${tip.text}</div>
                    </div>
                `).join('')}
            </div>
        ` : '';

        const modalContent = `
            <div style="padding: 10px; overflow-x: hidden;">
                 <div class="modal-animate-entry" style="text-align: center; margin-bottom: 24px;">
                    <div style="font-size: 10px; font-weight: 700; text-transform: uppercase; letter-spacing: 2px; color: rgba(255,255,255,0.3); margin-bottom: 6px;">${safeL('credit_score.title')}</div>
                    <div style="font-family: inherit; font-size: 48px; font-weight: 900; color: ${scoreColor}; line-height: 1; letter-spacing: -2px; padding: 10px 0;">${score}</div>
                    <div style="display: inline-block; font-size: 11px; font-weight: 700; color: ${scoreColor}; background: ${scoreColor}10; padding: 4px 12px; border-radius: 20px; text-transform: uppercase;">
                        ${score >= 700 ? safeL('credit_score.rating.excellent') : score >= 600 ? safeL('credit_score.rating.good') : safeL('credit_score.rating.needs_improvement')}
                    </div>
                </div>
                ${negativeBoxHTML}
                ${capacityHTML}
                ${factorsGridHTML}
                ${tipsHTML}
            </div>
        `;

        showModal(safeL('credit_score.dashboard_title'), modalContent, () => { closeModal(); }, safeL('common.close'));

        setTimeout(() => {
            const bars = document.querySelectorAll('.progress-bar-fill');
            bars.forEach(bar => {
                const target = bar.getAttribute('data-width');
                if (target) bar.style.width = target + '%';
            });
        }, 100);
    };

    function buildLoanCard(loan) {
        const statusClass = loan.status === 'pending' ? 'pending' : (loan.remaining_amount <= 0 ? 'paid' : (loan.status === 'defaulted' ? 'defaulted' : 'active'));
        const statusText  = loan.status === 'pending' ? safeL('loans.status.pending') : (loan.remaining_amount <= 0 ? safeL('loans.status.paid') : (loan.status === 'defaulted' ? safeL('loans.status.defaulted') : safeL('loans.status.active')));
        const colors      = { 'pending': { base: '#F59E0B', bg: 'rgba(245,158,11,0.1)' }, 'active': { base: '#3B82F6', bg: 'rgba(59,130,246,0.1)' }, 'paid': { base: '#10B981', bg: 'rgba(16,185,129,0.1)' }, 'defaulted': { base: '#EF4444', bg: 'rgba(239,68,68,0.1)' } }[statusClass] || { base: '#3B82F6', bg: 'rgba(59,130,246,0.1)' };
        return `
            <div class="modal-animate-entry glow-hover" onclick="showLoanDetailsModal(${loan.id})" style="background: rgba(26,26,32,0.92); border: 1px solid rgba(255,255,255,0.12); border-radius: 16px; padding: 24px; cursor: pointer; position: relative; overflow: hidden;">
                <div style="position:absolute;top:0;right:0;width:100px;height:100px;background:radial-gradient(circle at top right,${colors.base}20,transparent 70%);"></div>
                <div style="display:flex;justify-content:space-between;align-items:start;margin-bottom:20px;position:relative;z-index:1;">
                    <div>
                        <div style="font-size:11px;color:rgba(255,255,255,0.4);text-transform:uppercase;margin-bottom:4px;">${safeL('loans.loan_number')}${loan.id}</div>
                        <div style="font-size:18px;font-weight:700;color:white;">${loan.loan_type || safeL('loans.type_personal')}</div>
                    </div>
                    <div style="background:${colors.bg};color:${colors.base};padding:4px 10px;border-radius:6px;font-size:11px;font-weight:700;text-transform:uppercase;">${statusText}</div>
                </div>
                <div style="margin-bottom:20px;">
                    <div style="font-size:32px;font-weight:800;color:white;letter-spacing:-0.5px;">${formatMoney(loan.remaining_amount)}</div>
                    <div style="font-size:12px;color:rgba(255,255,255,0.4);">${safeL('loans.remaining_amount')}</div>
                </div>
                <div style="display:flex;justify-content:space-between;align-items:flex-end;border-top:1px solid rgba(255,255,255,0.05);padding-top:16px;">
                    <div>
                        <div style="font-size:14px;color:white;font-weight:600;">${formatMoney(loan.payment_amount)}</div>
                        <div style="font-size:11px;color:rgba(255,255,255,0.4);">${safeL('loans.weekly_rate')}</div>
                    </div>
                    <div style="width:32px;height:32px;background:rgba(255,255,255,0.05);border-radius:50%;display:flex;align-items:center;justify-content:center;">
                        <i class="fas fa-chevron-right" style="font-size:12px;color:rgba(255,255,255,0.5);"></i>
                    </div>
                </div>
            </div>`;
    }

    function displayLoans(loans) {
        console.log('[Loans] Displaying loans. Count:', loans ? loans.length : 0);
        const container = document.getElementById('loansList');
        if (!container) {
            console.error('[Loans] Container loansList not found in DOM!');
            return;
        }

        if (!loans || loans.length === 0) {
            console.log('[Loans] No active loans found.');
            container.innerHTML = `<div class="empty-state">${safeL('loans.no_loans')}</div>`;
            return;
        }

        // Split: active/pending vs paid/defaulted
        const activeLoansArr  = loans.filter(l => l.status === 'active' || l.status === 'pending');
        const historyLoansArr = loans.filter(l => l.status === 'paid'   || l.status === 'defaulted');

        let html = '';

        // -- Active / Pending grid
        if (activeLoansArr.length > 0) {
            html += `<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(350px,1fr));gap:24px;margin-bottom:${historyLoansArr.length > 0 ? '32px' : '0'};">
                ${activeLoansArr.map(loan => buildLoanCard(loan)).join('')}
            </div>`;
        } else {
            html += `<div class="empty-state" style="margin-bottom:${historyLoansArr.length > 0 ? '32px' : '0'};">${safeL('loans.no_loans')}</div>`;
        }

        // -- History section (collapsible)
        if (historyLoansArr.length > 0) {
            html += `
            <div id="loanHistorySection" style="border-top:1px solid rgba(255,255,255,0.06);padding-top:24px;">
                <div onclick="toggleLoanHistory()" style="display:flex;align-items:center;justify-content:space-between;cursor:pointer;padding:12px 16px;background:rgba(255,255,255,0.03);border:1px solid rgba(255,255,255,0.07);border-radius:12px;margin-bottom:0;transition:background 0.2s;" onmouseover="this.style.background='rgba(255,255,255,0.06)'" onmouseout="this.style.background='rgba(255,255,255,0.03)'">
                    <div style="display:flex;align-items:center;gap:12px;">
                        <div style="width:32px;height:32px;background:rgba(16,185,129,0.12);border-radius:8px;display:flex;align-items:center;justify-content:center;">
                            <i class="fas fa-history" style="color:#10B981;font-size:13px;"></i>
                        </div>
                        <div>
                            <div style="font-size:13px;font-weight:700;color:white;">Kreditverlauf</div>
                            <div style="font-size:11px;color:rgba(255,255,255,0.4);">${historyLoansArr.length} abgeschlossene Kredite · wirken sich auf den Score aus</div>
                        </div>
                    </div>
                    <i id="loanHistoryChevron" class="fas fa-chevron-down" style="color:rgba(255,255,255,0.4);font-size:13px;transition:transform 0.3s;"></i>
                </div>
                <div id="loanHistoryGrid" style="display:none;margin-top:16px;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:16px;">
                    ${historyLoansArr.map(loan => buildLoanCard(loan)).join('')}
                </div>
            </div>`;
        }

        container.innerHTML = html;
    }

    window.toggleLoanHistory = function () {
        const grid     = document.getElementById('loanHistoryGrid');
        const chevron  = document.getElementById('loanHistoryChevron');
        if (!grid) return;
        const isOpen = grid.style.display === 'grid';
        grid.style.display    = isOpen ? 'none' : 'grid';
        chevron.style.transform = isOpen ? 'rotate(0deg)' : 'rotate(180deg)';
    };

    window.showLoanDetailsModal = function (loanId) {
        const loan = _moduleLoans.find(l => l.id === loanId);
        if (!loan) return;

        // PENDING STATE - Non-interactive
        if (loan.status === 'pending') {
            const modalContent = `
                <div style="padding: 20px; text-align: center;">
                    <div style="width: 80px; height: 80px; background: rgba(245, 158, 11, 0.1); border-radius: 50%; display: flex; align-items: center; justify-content: center; margin: 0 auto 20px auto;">
                        <i class="fas fa-clock" style="font-size: 32px; color: #F59E0B;"></i>
                    </div>
                    <div style="font-size: 24px; font-weight: 700; color: white; margin-bottom: 10px;">${safeL('loans.pending_modal_title')}</div>
                    <p style="color: rgba(255,255,255,0.6); font-size: 14px; line-height: 1.5; margin-bottom: 0;">
                        ${safeL('loans.pending_modal_desc')}
                    </p>
                </div>
            `;
            // Open modal with HIDDEN buttons (Flag 6 = true)
            showModal(safeL('loans.status.pending'), modalContent, null, null, safeL('common.close'), true);
            return;
        }

        const statusClass = loan.remaining_amount <= 0 ? 'paid' : (loan.status === 'defaulted' ? 'defaulted' : 'active');
        const color = statusClass === 'paid' ? '#10B981' : (statusClass === 'defaulted' ? '#EF4444' : '#3B82F6');
        const modalContent = `
            <div style="padding: 10px;">
                <div style="background: linear-gradient(135deg, ${color}20 0%, rgba(255,255,255,0.02) 100%); border: 1px solid ${color}40; border-radius: 16px; padding: 24px; text-align: center; margin-bottom: 24px;">
                    <div style="font-size: 11px; text-transform: uppercase; letter-spacing: 2px; color: ${color}; margin-bottom: 8px; font-weight: 700;">${safeL('loans.current_remaining')}</div>
                    <div style="font-size: 42px; font-weight: 900; color: white; letter-spacing: -1px; margin-bottom: 4px; text-shadow: 0 0 20px ${color}40;"> ${formatMoney(loan.remaining_amount)} </div>
                </div>
                ${loan.remaining_amount > 0 ? `
                   <div style="display: flex; align-items: center; justify-content: space-between; background: rgba(255,255,255,0.02); padding: 16px; border-radius: 12px; margin-bottom: 24px; border: 1px solid rgba(255,255,255,0.05);">
                        <div style="display: flex; align-items: center; gap: 12px;">
                            <div style="width: 36px; height: 36px; border-radius: 10px; background: rgba(59, 130, 246, 0.15); display: flex; align-items: center; justify-content: center; color: #3B82F6;"> <i class="fas fa-sync-alt"></i> </div>
                            <div> <div style="font-size: 14px; font-weight: 600; color: white;">${safeL('loans.auto_pay')}</div> <div style="font-size: 11px; color: rgba(255,255,255,0.4);">${safeL('loans.auto_pay_desc')}</div> </div>
                        </div>
                        <label class="switch"> <input type="checkbox" ${loan.auto_pay ? 'checked' : ''} onchange="toggleAutoPay(${loan.id}, this.checked, event)"> <span class="slider round"></span> </label>
                    </div>
                    <button onclick="closeModal(); payLoan(${loan.id})" style="width: 100%; padding: 18px; background: linear-gradient(135deg, #10B981, #059669); border: none; border-radius: 14px; color: white; font-size: 16px; font-weight: 700; cursor: pointer; transition: all 0.3s; box-shadow: 0 4px 12px rgba(16, 185, 129, 0.3); text-transform: uppercase; letter-spacing: 1px; display: flex; align-items: center; justify-content: center; gap: 10px;"> <i class="fas fa-wallet"></i> ${safeL('loans.pay_btn')} </button>
                ` : `<div style="text-align: center; color: #10B981; font-weight: 700; padding: 20px; background: rgba(16, 185, 129, 0.1); border-radius: 12px;"> <i class="fas fa-check-circle" style="margin-right: 8px;"></i> ${safeL('loans.paid_fully')} </div>`}
            </div> `;

        // Hide default buttons (Flag 6 = true)
        showModal(safeL('loans.details_title'), modalContent, null, null, safeL('common.close'), true);
    };

    window.toggleAutoPay = (loanId, enabled, event) => {
        fetchNUI('toggleAutoPay', { loanId: loanId, enabled: enabled }).then(data => {
            if (!data.success) { if (event && event.target) event.target.checked = !enabled; showNotification({ type: 'error', title: safeL('common.error'), description: safeL('loans.error_autopay') }); } else { showNotification({ type: 'success', title: safeL('common.success'), description: safeL('loans.success_autopay') }); }
        });
    };

    window.payLoan = function (loanId) {
        const loan = _moduleLoans.find(l => l.id === loanId);
        if (!loan) return;
        const modalContent = ` <div style="padding: 10px;"> <div style="text-align: center; margin-bottom: 20px;"> <div style="font-size: 13px; color: rgba(255,255,255,0.5); margin-bottom: 5px;">${safeL('loans.outstanding_amount')}</div> <div style="font-size: 24px; font-weight: 700; color: white;">${formatMoney(loan.remaining_amount)}</div> </div>
                <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin-bottom: 20px;"> <div onclick="const el = document.getElementById('customPayAmount'); if(el) el.value = '${loan.payment_amount}';" style="background: rgba(255,255,255,0.05); padding: 15px; border-radius: 12px; text-align: center; cursor: pointer; border: 1px solid rgba(255,255,255,0.1); transition: all 0.2s;" onmouseover="this.style.background='rgba(255,255,255,0.1)'" onmouseout="this.style.background='rgba(255,255,255,0.05)'"> <div style="font-size: 11px; color: rgba(255,255,255,0.5); text-transform: uppercase;">${safeL('loans.one_installment')}</div> <div style="font-size: 16px; font-weight: 700; color: white;">${formatMoney(loan.payment_amount)}</div> </div> <div onclick="const el = document.getElementById('customPayAmount'); if(el) el.value = '${loan.remaining_amount}';" style="background: rgba(255,255,255,0.05); padding: 15px; border-radius: 12px; text-align: center; cursor: pointer; border: 1px solid rgba(255,255,255,0.1); transition: all 0.2s;" onmouseover="this.style.background='rgba(255,255,255,0.1)'" onmouseout="this.style.background='rgba(255,255,255,0.05)'"> <div style="font-size: 11px; color: rgba(255,255,255,0.5); text-transform: uppercase;">${safeL('loans.all')}</div> <div style="font-size: 16px; font-weight: 700; color: #10B981;">${formatMoney(loan.remaining_amount)}</div> </div> </div>
                <div class="input-group" style="margin-bottom: 10px;"> <label style="display: block; margin-bottom: 8px; font-size: 12px; color: rgba(255,255,255,0.6);">${safeL('loans.enter_amount')}</label> <input type="number" id="customPayAmount" class="modal-input" placeholder="0.00" value="${loan.payment_amount}" min="1" max="${loan.remaining_amount}" step="0.01" style="width: 100%; background: rgba(0,0,0,0.3); border: 1px solid rgba(255,255,255,0.1); padding: 12px; border-radius: 8px; color: white; font-size: 16px;"> </div> </div> `;
        showModal(safeL('loans.repay_title'), modalContent, () => {
            const inputEl = document.getElementById('customPayAmount');
            const amount = inputEl ? parseFloat(inputEl.value) : 0;
            if (!amount || amount <= 0) { showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.error_invalid_input') }); return; }
            if (amount > loan.remaining_amount + 1) { showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.amount_too_high') }); return; }
            closeModal();
            fetchNUI('payLoan', { loanId: loan.id, amount: amount }).then(data => { if (data.success) { showNotification({ type: 'success', title: safeL('common.success'), description: safeL('loans.payment_success') }); window.loadLoans(); if (window.updateBalances) window.updateBalances(); } else { showNotification({ type: 'error', title: safeL('common.error'), description: data.error || safeL('loans.payment_failed') }); } });
        }, safeL('loans.pay'), safeL('common.cancel'));
    };

    window.showLoanApplicationModal = function () {
        if (!availableOffers || availableOffers.length === 0) { showNotification({ type: 'error', title: safeL('loans.no_offers_title'), description: safeL('loans.no_offers_desc') }); return; }
        const offersHTML = availableOffers.map(offer => { return ` <div onclick="selectLoanOffer('${offer.id}')" style="background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.05); padding: 16px; border-radius: 12px; margin-bottom: 12px; cursor: pointer; transition: all 0.2s;" onmouseover="this.style.background='rgba(255,255,255,0.06)'" onmouseout="this.style.background='rgba(255,255,255,0.03)'"> <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;"> <div style="font-weight: 700; font-size: 16px;">${offer.label}</div> <div style="font-weight: 800; font-size: 18px; color: #3B82F6;">${formatMoney(offer.amount)}</div> </div> <div style="display: flex; gap: 15px; font-size: 12px; color: rgba(255,255,255,0.5);"> <span><i class="fas fa-percent"></i> ${(offer.interestRate * 100).toFixed(1)}% ${safeL('loans.interest')}</span> <span><i class="fas fa-tag"></i> ${formatMoney(offer.fee)} ${safeL('loans.fee')}</span> </div> </div> `; }).join('');
        showModal(safeL('loans.select_offer_title'), offersHTML, null, null, safeL('common.close'));
    };

    window.selectLoanOffer = function (id) {
        const offer = availableOffers.find(o => o.id === id);
        if (!offer) return;

        selectedLoanOffer = offer;

        // Close selection modal and show term selection
        closeModal();
        setTimeout(() => showTermSelection(), 300);
    }

    window.showTermSelection = function () {
        if (!selectedLoanOffer) return;

        const offer = selectedLoanOffer;
        const termDaysMap = { 'short': 7, 'medium': 30, 'long': 90 };

        const terms = [
            { id: 'short', days: 7, icon: '⚡' },
            { id: 'medium', days: 30, icon: '📅' },
            { id: 'long', days: 90, icon: '📆' }
        ];

        const termCards = terms.map(term => {
            const termDays = termDaysMap[term.id];
            const weeks = Math.ceil(termDays / 7); // Calculate weeks for payment
            const totalWithInterest = offer.amount * (1 + offer.interestRate);
            const weeklyPayment = totalWithInterest / weeks;

            return `
                <div class="term-option-card" onclick="selectTerm('${term.id}')">
                    <div class="term-icon">${term.icon}</div>
                    <div class="term-title">${safeL('loans.term_' + term.id)}</div>
                    <div class="term-duration">${safeL('loans.term_' + term.id + '_label')}</div>
                    <div class="term-desc">${safeL('loans.term_' + term.id + '_desc')}</div>
                    <div class="term-payment">
                        <span class="term-payment-label">${safeL('loans.weekly')} ${safeL('loans.payment_amount')}</span>
                        <span class="term-payment-value">${formatMoney(weeklyPayment)}</span>
                    </div>
                </div>
            `;
        }).join('');

        const modalHTML = `
            <div class="term-selection-container">
                <div class="term-selection-header">
                    <div class="term-selection-title">${safeL('loans.select_term_title')}</div>
                    <div class="term-selection-subtitle">${safeL('loans.select_term_subtitle')}</div>
                    <div class="term-selection-loan">${offer.label} - ${formatMoney(offer.amount)}</div>
                </div>
                <div class="term-options-grid">
                    ${termCards}
                </div>
            </div>
            <style>
                .term-selection-container { padding: 20px; }
                .term-selection-header { text-align: center; margin-bottom: 30px; }
                .term-selection-title { font-size: 24px; font-weight: 800; color: white; margin-bottom: 8px; }
                .term-selection-subtitle { font-size: 14px; color: rgba(255,255,255,0.6); margin-bottom: 12px; }
                .term-selection-loan { font-size: 16px; color: #6C5DD3; font-weight: 700; }
                .term-options-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; }
                .term-option-card {
                    background: rgba(255,255,255,0.03);
                    border: 2px solid rgba(255,255,255,0.1);
                    border-radius: 16px;
                    padding: 24px;
                    cursor: pointer;
                    transition: all 0.3s ease;
                    text-align: center;
                }
                .term-option-card:hover {
                    transform: translateY(-4px);
                    background: rgba(108, 93, 211, 0.1);
                    border-color: #6C5DD3;
                    box-shadow: 0 8px 24px rgba(108, 93, 211, 0.3);
                }
                .term-icon { font-size: 48px; margin-bottom: 16px; }
                .term-title { font-size: 18px; font-weight: 700; color: white; margin-bottom: 8px; }
                .term-duration { font-size: 14px; color: #6C5DD3; margin-bottom: 12px; font-weight: 600; }
                .term-desc { font-size: 12px; color: rgba(255,255,255,0.6); margin-bottom: 20px; min-height: 40px; }
                .term-payment { background: rgba(108, 93, 211, 0.15); padding: 12px; border-radius: 8px; }
                .term-payment-label { display: block; font-size: 11px; color: rgba(255,255,255,0.5); margin-bottom: 4px; }
                .term-payment-value { display: block; font-size: 20px; font-weight: 800; color: #8B5CF6; }
            </style>
        `;

        showModal(safeL('loans.select_term_title'), modalHTML, null, null, safeL('loans.back'), true);
    };

    window.selectTerm = function (termId) {
        if (!selectedLoanOffer) return;

        selectedLoanOffer.selectedTerm = termId;

        closeModal();
        setTimeout(() => showLoanDetails(), 300);
    };

    window.showLoanDetails = function () {
        if (!selectedLoanOffer) {
            showNotification({ type: 'warning', title: safeL('common.warning'), description: safeL('loans.select_loan_first') });
            return;
        }

        const offer = selectedLoanOffer;

        // Use selected term or fallback to offer.term
        const termToUse = offer.selectedTerm || offer.term || 'medium';

        // Map term strings to days (from Config.Loans.Terms: short=7, medium=30, long=90)
        const termDaysMap = { 'short': 7, 'medium': 30, 'long': 90 };
        const termDays = termDaysMap[termToUse] || 30;
        const months = Math.ceil(termDays / 30);
        const monthlyPayment = (offer.amount * (1 + offer.interestRate)) / months;
        const totalRepayment = offer.amount + (offer.amount * offer.interestRate) + offer.fee;

        let repaymentPlan = '';
        let remaining = totalRepayment;

        for (let i = 1; i <= months; i++) {
            const payment = i === months ? remaining : monthlyPayment;
            remaining -= payment;
            repaymentPlan += `<tr><td>${i}</td><td>${formatMoney(payment)}</td><td>${formatMoney(Math.max(0, remaining))}</td></tr>`;
        }

        const detailsHTML = `
            <div class="loan-details-container">
                <div class="loan-details-header">
                    <div class="loan-details-icon"><i class="fas fa-file-invoice-dollar"></i></div>
                    <div class="loan-details-title-section">
                        <div class="loan-details-type">${offer.label}</div>
                        <div class="loan-details-main-amount">${formatMoney(offer.amount)}</div>
                    </div>
                </div>
                <div class="loan-details-grid">
                    <div class="detail-item"><span class="detail-label">${safeL('loans.loan_amount')}</span><span class="detail-value">${formatMoney(offer.amount)}</span></div>
                    <div class="detail-item"><span class="detail-label">${safeL('loans.interest_rate')}</span><span class="detail-value orange">${(offer.interestRate * 100).toFixed(1)}%</span></div>
                    <div class="detail-item"><span class="detail-label">${safeL('loans.fee')}</span><span class="detail-value red">${formatMoney(offer.fee)}</span></div>
                    <div class="detail-item"><span class="detail-label">${safeL('loans.term_months')}</span><span class="detail-value">${months} ${safeL('loans.month')}</span></div>
                    <div class="detail-item highlight"><span class="detail-label">${safeL('loans.monthly_payment')}</span><span class="detail-value purple">${formatMoney(monthlyPayment)}</span></div>
                    <div class="detail-item highlight"><span class="detail-label">${safeL('loans.total_repayment')}</span><span class="detail-value purple">${formatMoney(totalRepayment)}</span></div>
                </div>
                <div class="repayment-plan-section">
                    <div class="repayment-plan-title">${safeL('loans.repayment_plan')}</div>
                    <table class="repayment-plan-table"><thead><tr><th>${safeL('loans.month')}</th><th>${safeL('loans.payment')}</th><th>${safeL('loans.remaining')}</th></tr></thead><tbody>${repaymentPlan}</tbody></table>
                </div>
                <div class="loan-details-actions">
                    <button class="loan-back-btn" onclick="showLoanApplicationModal()"><i class="fas fa-arrow-left"></i> ${safeL('loans.back')}</button>
                    <button class="loan-apply-btn" onclick="confirmLoanApplication()"><i class="fas fa-check"></i> ${safeL('loans.apply_loan')}</button>
                </div>
            </div>
            <style>
                .loan-details-container { padding: 20px; max-height: 70vh; overflow-y: auto; }
                .loan-details-header { display: flex; align-items: center; gap: 16px; background: linear-gradient(135deg, rgba(108, 93, 211, 0.15), rgba(139, 92, 246, 0.05)); padding: 20px; border-radius: 14px; margin-bottom: 24px; border: 1px solid rgba(108, 93, 211, 0.3); }
                .loan-details-icon { width: 56px; height: 56px; background: rgba(108, 93, 211, 0.2); border-radius: 12px; display: flex; align-items: center; justify-content: center; font-size: 28px; color: #8B5CF6; }
                .loan-details-type { font-size: 14px; color: rgba(255,255,255,0.6); margin-bottom: 4px; }
                .loan-details-main-amount { font-size: 32px; font-weight: 900; color: white; }
                .loan-details-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 16px; margin-bottom: 24px; }
                .detail-item { background: rgba(255,255,255,0.03); padding: 16px; border-radius: 10px; border: 1px solid rgba(255,255,255,0.05); }
                .detail-item.highlight { background: rgba(108, 93, 211, 0.1); border-color: rgba(108, 93, 211, 0.3); }
                .detail-label { display: block; font-size: 12px; color: rgba(255,255,255,0.5); margin-bottom: 6px; }
                .detail-value { display: block; font-size: 18px; font-weight: 700; color: white; }
                .detail-value.orange { color: #F59E0B; }
                .detail-value.red { color: #EF4444; }
                .detail-value.purple { color: #8B5CF6; }
                .repayment-plan-section { background: rgba(15, 23, 42, 0.6); padding: 20px; border-radius: 12px; margin-bottom: 20px; }
                .repayment-plan-title { font-size: 14px; font-weight: 700; color: rgba(255,255,255,0.7); margin-bottom: 16px; text-transform: uppercase; letter-spacing: 1px; }
                .repayment-plan-table { width: 100%; border-collapse: collapse; }
                .repayment-plan-table th { text-align: left; padding: 10px; font-size: 12px; color: rgba(255,255,255,0.5); border-bottom: 1px solid rgba(255,255,255,0.1); }
                .repayment-plan-table td { padding: 10px; font-size: 13px; color: white; border-bottom: 1px solid rgba(255,255,255,0.05); }
                .loan-details-actions { display: flex; gap: 12px; }
                .loan-back-btn, .loan-apply-btn { flex: 1; padding: 16px; border: none; border-radius: 12px; font-size: 15px; font-weight: 700; cursor: pointer; display: flex; align-items: center; justify-content: center; gap: 8px; transition: all 0.3s ease; }
                .loan-back-btn { background: rgba(255,255,255,0.05); color: white; border: 1px solid rgba(255,255,255,0.1); }
                .loan-back-btn:hover { background: rgba(255,255,255,0.1); }
                .loan-apply-btn { background: linear-gradient(135deg, #6C5DD3 0%, #8B5CF6 100%); color: white; box-shadow: 0 4px 12px rgba(108, 93, 211, 0.4); }
                .loan-apply-btn:hover { transform: translateY(-2px); box-shadow: 0 6px 20px rgba(108, 93, 211, 0.6); }
            </style>
        `;

        showModal(safeL('loans.loan_details_title'), detailsHTML, null, null, null, true);
    };

    window.confirmLoanApplication = function () {
        if (!selectedLoanOffer) return;
        const offer = selectedLoanOffer;
        const termToUse = offer.selectedTerm || offer.term || 'medium';
        closeModal();
        fetchNUI('applyLoan', { amount: offer.amount, term: termToUse, type: offer.id }).then(res => {
            if (res.success) {
                showNotification({ type: 'success', title: safeL('loans.approved'), description: safeL('loans.approved_desc') });
                selectedLoanOffer = null;
                window.loadLoans();
                if (window.updateBalances) window.updateBalances();
            } else {
                showNotification({ type: 'error', title: safeL('loans.rejected'), description: res.error || safeL('loans.application_error') });
            }
        });
    };

})();
