import 'package:flutter/material.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';

class DeliveryAddressDialog extends StatefulWidget {
  const DeliveryAddressDialog({
    super.key,
    required this.initialAddress,
    required this.name,
    required this.phone,
  });

  final DeliveryAddress? initialAddress;
  final String name;
  final String phone;

  @override
  State<DeliveryAddressDialog> createState() => _DeliveryAddressDialogState();
}

class _DeliveryAddressDialogState extends State<DeliveryAddressDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final address = widget.initialAddress;
    _controllers = {
      'recipientName': TextEditingController(
        text: address?.recipientName ?? widget.name,
      ),
      'phone': TextEditingController(text: address?.phone ?? widget.phone),
      'addressLine1': TextEditingController(text: address?.addressLine1 ?? ''),
      'addressLine2': TextEditingController(text: address?.addressLine2 ?? ''),
      'city': TextEditingController(text: address?.city ?? ''),
      'state': TextEditingController(text: address?.state ?? ''),
      'postalCode': TextEditingController(text: address?.postalCode ?? ''),
      'country': TextEditingController(text: address?.country ?? ''),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validate(String? value, String field) {
    return DeliveryAddress.validationErrorFor(field, value ?? '');
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      DeliveryAddress(
        recipientName: _controllers['recipientName']!.text.trim(),
        phone: _controllers['phone']!.text.trim(),
        addressLine1: _controllers['addressLine1']!.text.trim(),
        addressLine2: _controllers['addressLine2']!.text.trim(),
        city: _controllers['city']!.text.trim(),
        state: _controllers['state']!.text.trim(),
        postalCode: _controllers['postalCode']!.text.trim(),
        country: _controllers['country']!.text.trim(),
      ),
    );
  }

  Widget _field(String key, String label, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey('delivery-address-$key'),
        controller: _controllers[key],
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.words,
        maxLength: switch (key) {
          'recipientName' || 'city' || 'state' || 'country' => 100,
          'phone' || 'postalCode' => 32,
          'addressLine1' || 'addressLine2' => 200,
          _ => null,
        },
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
        validator: (value) => _validate(value, key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delivery address'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("We'll save this address for your next order."),
                const SizedBox(height: 16),
                _field('recipientName', 'Recipient name'),
                _field(
                  'phone',
                  'Phone number',
                  keyboardType: TextInputType.phone,
                ),
                _field('addressLine1', 'Street address'),
                _field('addressLine2', 'Apartment, suite, etc. (optional)'),
                _field('city', 'City'),
                _field('state', 'State or province'),
                _field('postalCode', 'Postal code'),
                _field('country', 'Country'),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save and continue'),
        ),
      ],
    );
  }
}
