import 'package:flutter/material.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/input_service.dart';
import '../../core/theme/app_colors.dart';

String _userCurrencySymbol() {
  final iso = AuthService.instance.currentUser?.countryIsoCode ?? '';
  return InputService.currencySymbol(InputService.currencyForCountry(iso));
}

/// Agri-Finance & Micro-Lending Hub (Pages 20–23), adapted for multi-country
/// global usage using the signed-in user's selected country currency.
class LendingHubScreen extends StatelessWidget {
  const LendingHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          title: const Text('Agri-Finance & Lending'),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Loan Process'),
              Tab(text: 'Dashboard'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _LendingOverviewTab(),
            _LoanProcessTab(),
            _MemberLoanDashboardTab(),
          ],
        ),
      ),
    );
  }
}

class _LendingOverviewTab extends StatelessWidget {
  const _LendingOverviewTab();

  @override
  Widget build(BuildContext context) {
    final sym = _userCurrencySymbol();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Farmer Credit Scoring (Page 20)
        _FinanceCard(
          icon: Icons.speed_rounded,
          title: 'Farmer Credit Scoring',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Credit Score: 720',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentMint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Good',
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDarkGreen),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const LinearProgressIndicator(
                value: 0.72,
                color: AppColors.primaryGreen,
                backgroundColor: AppColors.accentMint,
              ),
              const SizedBox(height: 10),
              const Text(
                'Input Usage  •  Yield History  •  Repayment Record',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Loan Tracking (Page 20 - user country currency)
        _FinanceCard(
          icon: Icons.account_balance_wallet_rounded,
          title: 'Loan Tracking',
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _AmountColumn(label: 'Disbursed', value: '${sym}1,200', color: AppColors.textPrimary),
                  _AmountColumn(label: 'Repaid', value: '${sym}480', color: AppColors.success),
                  _AmountColumn(label: 'Due', value: '${sym}720', color: AppColors.error),
                ],
              ),
              const SizedBox(height: 12),
              const LinearProgressIndicator(
                value: 0.40,
                color: AppColors.primaryGreen,
                backgroundColor: AppColors.accentMint,
              ),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Loan Disbursed', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  Text('Installment Paid', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  Text('Next Due in 5 Days', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Bank Integration & Smart Contracts (Page 20)
        const _FinanceCard(
          icon: Icons.account_balance_rounded,
          title: 'Bank Integration & Smart Contracts',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• Global AgriBank • Co-op Credit • MicroFinance Partner', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Text('• Direct Lending Enabled', style: TextStyle(fontSize: 13.5, color: AppColors.primaryGreen, fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Text('• Linking Produce with Supply Chain Contracts', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoanProcessTab extends StatelessWidget {
  const _LoanProcessTab();

  static const List<String> _steps = [
    'Photo Verification',
    'National ID / QR Code Scan',
    'Group Member Mapping',
    'Manager Approval',
    'Create Loan Index',
    'Approve for Loan Index',
    'Loan Disbursement',
    'Loan Collection',
    'Transfer of Loan',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ..._steps.map(
          (step) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    step,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Loan application step verified (Frontend Demo)'),
                backgroundColor: AppColors.primaryGreen,
              ),
            );
          },
          child: const Text('NEXT'),
        ),
      ],
    );
  }
}

class _MemberLoanDashboardTab extends StatelessWidget {
  const _MemberLoanDashboardTab();

  @override
  Widget build(BuildContext context) {
    final sym = _userCurrencySymbol();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Member Header Card (Page 23)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.accentMint,
                child: Icon(Icons.person_rounded, size: 30, color: AppColors.primaryGreen),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Member Farmer', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('ID: MBR123456  •  Loan No: LN987654', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _GradientSummaryCard(
          title: 'Loan Details',
          lines: ['Loan Amount: ${sym}1,200', 'Start Date: 10/02/2026', 'Status: Active'],
          colors: const [Color(0xFF0B3C78), Color(0xFF1565C0)],
        ),
        const SizedBox(height: 10),
        _GradientSummaryCard(
          title: 'Repayment Summary',
          lines: ['Installment: ${sym}60', 'Installments Paid: 12', 'Remaining: 8'],
          colors: const [Color(0xFF00695C), Color(0xFF00897B)],
        ),
        const SizedBox(height: 10),
        _GradientSummaryCard(
          title: "Today's Collection",
          lines: ['Due Today: ${sym}60', 'Amount Collected: ${sym}48'],
          colors: const [Color(0xFF1B5E20), Color(0xFF2E7D32)],
        ),
        const SizedBox(height: 10),
        _GradientSummaryCard(
          title: 'Balance Status',
          lines: ['Remaining Installments: 8', 'Balance Amount: ${sym}480'],
          colors: const [Color(0xFFE65100), Color(0xFFF57C00)],
        ),
      ],
    );
  }
}

class _FinanceCard extends StatelessWidget {
  const _FinanceCard({required this.icon, required this.title, required this.child});

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryGreen, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.divider),
          child,
        ],
      ),
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}

class _GradientSummaryCard extends StatelessWidget {
  const _GradientSummaryCard({
    required this.title,
    required this.lines,
    required this.colors,
  });

  final String title;
  final List<String> lines;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 8),
          ...lines.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                line,
                style: TextStyle(fontSize: 13.5, color: Colors.white.withValues(alpha: 0.94), fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
