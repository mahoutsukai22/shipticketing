import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../../../models/models.dart';

class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentMethodsAsync = ref.watch(paymentMethodsProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Payment Methods'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: paymentMethodsAsync.when(
        data: (methods) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (methods.any((m) => m.type == 'VISA' || m.type == 'Mastercard')) ...[
                const Text(
                  'Your Saved Cards',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                ...methods
                    .where((m) => m.type == 'VISA' || m.type == 'Mastercard')
                    .map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _buildCreditCard(context, ref, m),
                        )),
              ],
              const SizedBox(height: 16),
              const Text(
                'Digital Wallets',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _buildWalletItem(context, ref, 'GCash', methods.any((m) => m.type == 'GCash')),
              _buildWalletItem(context, ref, 'Maya', methods.any((m) => m.type == 'Maya')),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: () => _showAddCardDialog(context, ref),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add New Card'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildCreditCard(BuildContext context, WidgetRef ref, PaymentMethod method) {
    return Dismissible(
      key: Key(method.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) async {
        await ref.read(supabaseServiceProvider).deletePaymentMethod(method.id);
        ref.invalidate(paymentMethodsProvider);
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: method.isDefault ? Border.all(color: AppTheme.primaryColor, width: 2) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                method.type == 'VISA' ? Icons.credit_card : Icons.credit_card_outlined,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.type,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '**** **** **** ${method.lastFour}',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                  ),
                ],
              ),
            ),
            if (method.isDefault)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'DEFAULT',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletItem(BuildContext context, WidgetRef ref, String name, bool isLinked) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet_outlined, color: Colors.blueAccent),
          const SizedBox(width: 16),
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          if (isLinked)
            const Text('Linked', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
          else
            TextButton(
              onPressed: () => _linkWallet(context, ref, name),
              child: const Text('Link', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  void _linkWallet(BuildContext context, WidgetRef ref, String name) async {
    final user = ref.read(supabaseServiceProvider).currentUser;
    if (user == null) return;

    final method = PaymentMethod(
      id: '', // Supabase will generate this
      userId: user.id,
      type: name,
      lastFour: '0000',
      isDefault: false,
    );

    await ref.read(supabaseServiceProvider).addPaymentMethod(method);
    ref.invalidate(paymentMethodsProvider);
  }

  void _showAddCardDialog(BuildContext context, WidgetRef ref) {
    final numberController = TextEditingController();
    final expiryController = TextEditingController();
    String type = 'VISA';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add New Card'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: type,
                isExpanded: true,
                items: ['VISA', 'Mastercard']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (val) => setState(() => type = val!),
              ),
              TextField(
                controller: numberController,
                decoration: const InputDecoration(labelText: 'Card Number'),
                keyboardType: TextInputType.number,
                maxLength: 16,
              ),
              TextField(
                controller: expiryController,
                decoration: const InputDecoration(labelText: 'Expiry (MM/YY)'),
                keyboardType: TextInputType.datetime,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final user = ref.read(supabaseServiceProvider).currentUser;
                if (user == null || numberController.text.length < 4) return;

                final method = PaymentMethod(
                  id: '',
                  userId: user.id,
                  type: type,
                  lastFour: numberController.text.substring(numberController.text.length - 4),
                  expiry: expiryController.text,
                  isDefault: false,
                );

                await ref.read(supabaseServiceProvider).addPaymentMethod(method);
                ref.invalidate(paymentMethodsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
